"use client";

import { useState, type FormEvent } from "react";
import Link from "next/link";
import { useForm } from "@formspree/react";
import { ArrowRight, Check, Loader2 } from "lucide-react";
import { cx } from "@/lib/cx";
import { formspreeFormId } from "@/lib/site";
import { fieldInput } from "@/lib/ui";

type WaitlistFields = { email: string };

const EMAIL_PATTERN = /^[^\s@]+@[^\s@]+\.[A-Za-z]{2,}$/;

/** Codes whose default copy is too technical to show a visitor. */
const FRIENDLY_ERRORS: Record<string, string> = {
  BLOCKED:
    "This request was blocked. Please try again, or use a different network.",
  FORM_NOT_FOUND:
    "The early-access form is temporarily unavailable. Please try again later.",
  INACTIVE:
    "The early-access form is temporarily unavailable. Please try again later.",
  REQUIRED_FIELD_EMPTY: "Enter your email address.",
  TYPE_EMAIL: "Enter a valid email address, like name@example.com.",
};

const NETWORK_ERROR =
  "We couldn't send that request. Check your connection and try again.";

/**
 * Formspree reports transport failures (offline, DNS, CORS) as a codeless
 * error carrying the raw exception message, which is not fit for a visitor.
 */
function friendlyMessage(code: string | undefined, message: string): string {
  if (code && FRIENDLY_ERRORS[code]) return FRIENDLY_ERRORS[code];
  if (!code || code === "UNSPECIFIED") return NETWORK_ERROR;
  return message;
}

export function WaitlistForm() {
  const [state, handleSubmit, reset] = useForm<WaitlistFields>(formspreeFormId);

  const [email, setEmail] = useState("");
  const [fieldError, setFieldError] = useState<string | null>(null);
  const [networkError, setNetworkError] = useState<string | null>(null);
  const [submittedEmail, setSubmittedEmail] = useState("");

  const formErrors = state.errors?.getFormErrors() ?? [];
  const emailErrors = state.errors?.getFieldErrors("email") ?? [];

  const emailError =
    fieldError ??
    (emailErrors[0]
      ? friendlyMessage(emailErrors[0].code, emailErrors[0].message)
      : null);

  const formError =
    networkError ??
    (formErrors[0]
      ? friendlyMessage(formErrors[0].code, formErrors[0].message)
      : null);

  async function onSubmit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    if (state.submitting) return;

    const trimmedEmail = email.trim().toLowerCase();

    if (!EMAIL_PATTERN.test(trimmedEmail)) {
      setFieldError("Enter a valid email address, like name@example.com.");
      return;
    }

    setFieldError(null);
    setNetworkError(null);
    setSubmittedEmail(trimmedEmail);

    try {
      await handleSubmit(event);
    } catch {
      // Safety net: if the request throws outside Formspree's own handling,
      // clear the in-flight flag instead of leaving the button disabled.
      reset();
      setNetworkError(NETWORK_ERROR);
    }
  }

  function startOver() {
    reset();
    setEmail("");
    setFieldError(null);
    setNetworkError(null);
  }

  if (state.succeeded) {
    return (
      <div
        role="status"
        aria-live="polite"
        className="rounded-[var(--radius-card)] border border-line bg-white p-6 text-left"
      >
        <div className="flex items-start gap-3.5">
          <span className="grid size-10 shrink-0 place-items-center rounded-full bg-ink text-white">
            <Check size={18} strokeWidth={2.2} />
          </span>
          <div>
            <p className="text-[18px] font-medium leading-[1.35] tracking-[-0.02em]">
              You&rsquo;re on the list. We&rsquo;ll be in touch.
            </p>
            <p className="mt-1.5 text-[14.5px] leading-[1.6] text-ink-2">
              You&rsquo;ll hear from us when the next build is ready.
            </p>
          </div>
        </div>
        <p className="mt-5 border-t border-line pt-4 font-mono text-[11px] uppercase tracking-[0.12em] text-[#7c7c77]">
          {submittedEmail || email}
        </p>
        <button
          type="button"
          onClick={startOver}
          className="mt-3 text-[13.5px] text-ink-2 underline decoration-line-strong underline-offset-4 transition-colors hover:text-ink hover:decoration-ink"
        >
          Use a different email
        </button>
      </div>
    );
  }

  const submitting = state.submitting;

  return (
    <form onSubmit={onSubmit} noValidate>
      <div className="flex flex-col gap-2.5 sm:flex-row">
        <div className="min-w-0 flex-1">
          <label htmlFor="waitlist-email" className="sr-only">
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
            aria-invalid={emailError ? "true" : "false"}
            aria-describedby={emailError ? "waitlist-email-error" : undefined}
            required
            disabled={submitting}
            className={cx(fieldInput, "h-12 text-[15.5px]")}
          />
        </div>

        <button
          type="submit"
          disabled={submitting}
          className="inline-flex h-12 shrink-0 items-center justify-center gap-2 rounded-md bg-ink px-6 text-[15px] font-medium text-white transition-colors duration-200 hover:bg-black disabled:cursor-not-allowed disabled:opacity-70"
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
      </div>

      {/* Formspree treats a filled `_gotcha` as spam. Hidden from view and AT. */}
      <div hidden aria-hidden="true">
        <label htmlFor="waitlist-gotcha">Company website</label>
        <input
          id="waitlist-gotcha"
          name="_gotcha"
          type="text"
          tabIndex={-1}
          autoComplete="off"
        />
      </div>
      <input type="hidden" name="source" value="ONYX landing page" />

      <div aria-live="polite">
        {emailError ? (
          <p
            id="waitlist-email-error"
            role="alert"
            className="mt-2.5 text-[13.5px] leading-[1.5] text-[#a8492f]"
          >
            {emailError}
          </p>
        ) : null}
        {formError ? (
          <p
            role="alert"
            className="mt-2.5 rounded-md border border-[#e7d5cf] bg-[#fbf4f1] px-3 py-2.5 text-left text-[13.5px] leading-[1.55] text-[#8f3d28]"
          >
            {formError}
          </p>
        ) : null}
      </div>

      <p className="mt-3.5 text-[13px] leading-[1.65] text-[#777777]">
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
