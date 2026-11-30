import { appendFile, mkdir, readFile } from "node:fs/promises";
import path from "node:path";

export type WaitlistInput = {
  email: string;
  name: string;
  source: string;
};

export type WaitlistEntry = WaitlistInput & {
  createdAt: string;
};

export type WaitlistResult = {
  status: "created" | "existing";
};

function dataFile(): string {
  const configured = process.env.WAITLIST_FILE?.trim();
  return configured && configured.length > 0
    ? configured
    : path.join(process.cwd(), "data", "waitlist.jsonl");
}

async function readEntries(file: string): Promise<WaitlistEntry[]> {
  try {
    const raw = await readFile(file, "utf8");
    return raw
      .split("\n")
      .filter((line) => line.trim().length > 0)
      .flatMap((line) => {
        try {
          const parsed = JSON.parse(line) as Partial<WaitlistEntry>;
          if (typeof parsed.email !== "string") return [];
          return [
            {
              email: parsed.email,
              name: typeof parsed.name === "string" ? parsed.name : "",
              source: typeof parsed.source === "string" ? parsed.source : "landing",
              createdAt:
                typeof parsed.createdAt === "string"
                  ? parsed.createdAt
                  : new Date(0).toISOString(),
            } satisfies WaitlistEntry,
          ];
        } catch {
          return [];
        }
      });
  } catch (error) {
    if ((error as NodeJS.ErrnoException).code === "ENOENT") return [];
    throw error;
  }
}

/**
 * Forward a saved signup to the configured durable sink.
 * The local file is already the source of truth at this point, so a mirror
 * failure is logged instead of being reported to the visitor as a success.
 */
async function mirror(entry: WaitlistEntry): Promise<void> {
  const url = process.env.WAITLIST_WEBHOOK_URL?.trim();
  if (!url) return;

  const token = process.env.WAITLIST_WEBHOOK_TOKEN?.trim();
  try {
    const response = await fetch(url, {
      method: "POST",
      headers: {
        "content-type": "application/json",
        ...(token ? { authorization: `Bearer ${token}` } : {}),
      },
      body: JSON.stringify(entry),
      signal: AbortSignal.timeout(5000),
      cache: "no-store",
    });
    if (!response.ok) {
      console.error(
        `[waitlist] webhook mirror rejected the entry (${response.status})`,
      );
    }
  } catch (error) {
    console.error("[waitlist] webhook mirror failed", error);
  }
}

// Serialise writes within a process so two submissions cannot interleave.
let queue: Promise<unknown> = Promise.resolve();

export async function addToWaitlist(input: WaitlistInput): Promise<WaitlistResult> {
  const run = async (): Promise<WaitlistResult> => {
    const file = dataFile();
    await mkdir(path.dirname(file), { recursive: true });

    const entries = await readEntries(file);
    if (entries.some((entry) => entry.email === input.email)) {
      return { status: "existing" };
    }

    const entry: WaitlistEntry = {
      ...input,
      createdAt: new Date().toISOString(),
    };

    await appendFile(file, `${JSON.stringify(entry)}\n`, {
      encoding: "utf8",
      mode: 0o600,
    });

    await mirror(entry);
    return { status: "created" };
  };

  const result = queue.then(run, run);
  queue = result.catch(() => undefined);
  return result;
}
