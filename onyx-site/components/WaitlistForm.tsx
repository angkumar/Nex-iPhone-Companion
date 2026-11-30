"use client";

import { useRef, useState, type FormEvent } from "react";
import Link from "next/link";
import { ArrowRight, Check, Loader2 } from "lucide-react";
import { cx } from "@/lib/cx";
import { fieldInput, fieldLabel } from "@/lib/ui";

type Status = "idle" | "submitting" | "success" | "error";

type WaitlistResponse = {
  ok?: boolean;
  status?: "created" | "existing";
  error?: string;
};

const EMAIL_PATTERN = /^[^\s@]+@[^\s@]+\.[A-Za-z]{2,}$/;

export function WaitlistForm() {
  const [email, setEmail] = useState("");
  const [status, setStatus] = useState<Status>("idle");
  const [fieldError, setFieldError] = useState<string | null>(null);
  const [message, setMessage] = useState("");
  const [submittedEmail, setSubmittedEmail] = useState("");
  const inflight = useRef(false);

  async function handleSubmit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    if (inflight.current) return;

    const trimmedEmail = email.trim().toLowerCase();

    if (!EMAIL_PATTERN.test(trimmedEmail)) {
      setFieldError("Enter a valid email address, like name@example.com.");
      return;
    }

    setFieldError(null);
    setMessage("");
    setStatus("submitting");
    inflight.current = true;

    const form = event.currentTarget;
    const honeypot =
      form.querySelector<HTMLInputElement>('input[name="website"]')?.value ?? "";

    try {
      const response = await fetch("/api/waitlist", {
        method: "POST",
        headers: { "content-type": "application/json" },
        body: JSON.stringify({
          name: "",
          email: trimmedEmail,
          website: honeypot,
          source: "landing",
        }),
      });

      const data = (await response.json().catch(() => ({}))) as WaitlistResponse;

      if (!response.ok || !data.ok) {
        setStatus("error");
        setMessage(
          data.error ?? "We couldn't save your request. Please try again.",
        );
        return;
      }

      setSubmittedEmail(trimmedEmail);
      setStatus("success");
      setMessage(
        data.status === "existing"
          ? "This email was already on the list — you're all set."
          : "You'll hear from us when the next build is ready.",
      );
    } catch {
      setStatus("error");
      setMessage(
        "We couldn't reach the server. Check your connection and try again.",
      );
    } finally {
      inflight.current = false;
    }
  }

  function resetForm() {
    setStatus("idle");
    setEmail("");
    setMessage("");
    setFieldError(null);
  }

  if (status === "success") {
    return (
      <div role="status" aria-live="polite" className="py-1">
        <span className="grid size-10 place-items-center rounded-full bg-ink text-white">
          <Check size={18} strokeWidth={2.2} />
        </span>
        <p className="mt-5 text-[18px] font-medium leading-[1.35] tracking-[-0.02em]">
          You&rsquo;re on the list. We&rsquo;ll be in touch.
        </p>
        <p className="mt-2 text-[14px] leading-[1.6] text-ink-2">{message}</p>
        <p className="mt-5 border-t border-line pt-4 font-mono text-[10.5px] uppercase tracking-[0.12em] text-[#7c7c77]">
          {submittedEmail}
        </p>
        <button
          type="button"
          onClick={resetForm}
          className="mt-4 text-[12.5px] text-ink-2 underline decoration-line-strong underline-offset-4 transition-colors hover:text-ink hover:decoration-ink"
        >
          Use a different email
        </button>
      </div>
    );
  }

  const submitting = status === "submitting";

  return (
    <form onSubmit={handleSubmit} noValidate>
      <div className="space-y-4">
        <div>
          <label htmlFor="waitlist-email" className={fieldLabel}>
            Email
          </label>
          <input
            id="waitlist-email"
            name="email"
            type="email"
            inputMode="email"
            autoComplete="email"
            value={email}
            onChange={(event) => {
              setEmail(event.target.value);
              if (fieldError) setFieldError(null);
            }}
            placeholder="you@example.com"
            aria-invalid={fieldError ? "true" : "false"}
            aria-describedby={fieldError ? "waitlist-email-error" : undefined}
            required
            disabled={submitting}
            className={cx(fieldInput, "mt-2")}
          />
          {fieldError ? (
            <p
              id="waitlist-email-error"
              role="alert"
              className="mt-2 text-[12.5px] leading-[1.5] text-[#a8492f]"
            >
              {fieldError}
            </p>
          ) : null}
        </div>

        <div aria-hidden="true" className="absolute -left-[9999px] h-0 w-0 overflow-hidden">
          <label htmlFor="waitlist-website">Company website</label>
          <input
            id="waitlist-website"
            name="website"
            type="text"
            tabIndex={-1}
            autoComplete="off"
          />
        </div>
      </div>

      <button
        type="submit"
        disabled={submitting}
        className="mt-6 inline-flex h-11 w-full items-center justify-center gap-2 rounded-md bg-ink px-5 text-[14px] font-medium text-white transition-colors duration-200 hover:bg-black disabled:cursor-not-allowed disabled:opacity-70"
      >
        {submitting ? (
          <>
            <Loader2 size={15} strokeWidth={2} className="animate-spin" />
            Requesting access
          </>
        ) : (
          <>
            Request early access
            <ArrowRight size={15} strokeWidth={1.9} />
          </>
        )}
      </button>

      <div aria-live="polite" className="min-h-0">
        {status === "error" && message ? (
          <p
            role="alert"
            className="mt-3 rounded-md border border-[#e7d5cf] bg-[#fbf4f1] px-3 py-2.5 text-[12.5px] leading-[1.55] text-[#8f3d28]"
          >
            {message}
          </p>
        ) : null}
      </div>

      <p className="mt-4 text-[12px] leading-[1.65] text-[#777777]">
        By requesting access you agree to our{" "}
        <Link
          href="/privacy"
          className="text-ink-2 underline decoration-line-strong underline-offset-2 transition-colors hover:text-ink hover:decoration-ink"
        >
          Privacy Policy
        </Link>
        .
      </p>
    </form>
  );
}
