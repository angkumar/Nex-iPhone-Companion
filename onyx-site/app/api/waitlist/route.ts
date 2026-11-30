import { NextResponse } from "next/server";
import { addToWaitlist } from "@/lib/waitlist";

export const runtime = "nodejs";
export const dynamic = "force-dynamic";

const EMAIL_PATTERN = /^[^\s@]+@[^\s@]+\.[A-Za-z]{2,}$/;
const RATE_LIMIT = 6;
const RATE_WINDOW_MS = 10 * 60 * 1000;

const buckets = new Map<string, { count: number; resetAt: number }>();

function isRateLimited(key: string): boolean {
  const now = Date.now();
  const bucket = buckets.get(key);

  if (!bucket || bucket.resetAt <= now) {
    buckets.set(key, { count: 1, resetAt: now + RATE_WINDOW_MS });
    return false;
  }

  bucket.count += 1;
  return bucket.count > RATE_LIMIT;
}

function json(
  body: Record<string, unknown>,
  status: number,
): NextResponse {
  return NextResponse.json(body, {
    status,
    headers: { "cache-control": "no-store" },
  });
}

export async function POST(request: Request): Promise<NextResponse> {
  const contentType = request.headers.get("content-type") ?? "";
  if (!contentType.includes("application/json")) {
    return json({ error: "Unsupported request." }, 415);
  }

  const payload: unknown = await request.json().catch(() => null);
  if (!payload || typeof payload !== "object") {
    return json({ error: "We couldn't read that request. Please try again." }, 400);
  }

  const body = payload as Record<string, unknown>;

  // Honeypot: real people never fill this field.
  if (typeof body.website === "string" && body.website.trim().length > 0) {
    return json({ ok: true, status: "created" }, 201);
  }

  const email =
    typeof body.email === "string" ? body.email.trim().toLowerCase() : "";
  const name = typeof body.name === "string" ? body.name.trim().slice(0, 80) : "";
  const source =
    typeof body.source === "string" && body.source.length > 0
      ? body.source.slice(0, 60)
      : "landing";

  if (email.length === 0) {
    return json({ error: "Enter your email address." }, 400);
  }

  if (email.length > 254 || !EMAIL_PATTERN.test(email)) {
    return json({ error: "That email address doesn't look right." }, 400);
  }

  const forwarded = request.headers.get("x-forwarded-for");
  const ip = forwarded?.split(",")[0]?.trim() || "local";

  if (isRateLimited(ip)) {
    return json(
      { error: "Too many requests. Please try again in a few minutes." },
      429,
    );
  }

  try {
    const result = await addToWaitlist({ email, name, source });
    return json(
      { ok: true, status: result.status },
      result.status === "created" ? 201 : 200,
    );
  } catch (error) {
    console.error("[waitlist] could not persist the submission", error);
    return json(
      {
        error:
          "We couldn't save your request. Please try again in a moment.",
      },
      503,
    );
  }
}
