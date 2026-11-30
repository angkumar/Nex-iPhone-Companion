import type { Metadata } from "next";
import Link from "next/link";
import { ArrowLeft } from "lucide-react";
import { Wordmark } from "@/components/Wordmark";
import { projectRepository } from "@/lib/site";

export const metadata: Metadata = {
  title: "Privacy",
  description:
    "How the current ONYX build handles your information: what stays on your device, what is sent for hosted AI inference, and what the early-access list stores.",
  alternates: { canonical: "/privacy" },
};

const sections = [
  {
    heading: "What stays on your device",
    body: [
      "Your events, tasks, reminders, chat messages, profile and preferences are stored on your iPhone by the app itself, using SwiftData. The current build has no ONYX account and no cloud sync, so this data is not mirrored to a server we run.",
      "Deleting the app removes that local data. ONYX does not currently offer a separate account-level deletion flow, because there is no account.",
    ],
  },
  {
    heading: "What leaves your device",
    body: [
      "Nova needs a hosted model to respond. When you send a message, ONYX sends your message, the last few messages in the conversation, your event list, your open task list, and the current date, time and time zone to Groq, a third-party AI inference provider.",
      "That request leaves your device and is handled under Groq's terms and privacy policy. ONYX does not control that processing.",
      "The current build is pre-release and ships with an assistant key inside the app. Treat it as a preview: do not enter information you would not want disclosed.",
    ],
  },
  {
    heading: "Voice",
    body: [
      "When you use voice, speech is transcribed with Apple's Speech framework on supported devices. Apple's speech recognition may use Apple's servers depending on the device and language, so a connection can be required.",
      "Neural speech generation with the Kokoro voice model runs on the device after the model is downloaded. That download is fetched once and stored locally.",
    ],
  },
  {
    heading: "The early-access list",
    body: [
      "If you request early access on this website, we store the email address you submit and, if you provide it, your name. We use them only to contact you about ONYX early access and product progress.",
      "We do not sell this list or add you to unrelated marketing. To have your details removed, open an issue on the project repository and ask.",
    ],
  },
  {
    heading: "What we do not claim",
    body: [
      "ONYX does not offer end-to-end encryption. We do not claim that all AI processing happens on your device, and the app has not been independently audited.",
      "Privacy and security are ongoing work. As the product gains accounts, sync and a backend proxy, this page will describe those systems before they ship.",
    ],
  },
  {
    heading: "Changes",
    body: [
      "This policy reflects the pre-release build on the date below. Material changes will be reflected here with a new date.",
    ],
  },
];

export default function PrivacyPage() {
  return (
    <div className="min-h-dvh bg-paper">
      <header className="border-b border-line">
        <div className="container-page flex h-16 items-center justify-between md:h-[74px]">
          <Link href="/" aria-label="ONYX home" className="transition-opacity hover:opacity-70">
            <Wordmark />
          </Link>
          <Link
            href="/"
            className="inline-flex items-center gap-2 text-[13px] text-ink-2 transition-colors hover:text-ink"
          >
            <ArrowLeft size={14} strokeWidth={1.8} />
            Back to site
          </Link>
        </div>
      </header>

      <main className="container-page pb-24 pt-14 md:pt-20">
        <div className="max-w-[680px]">
          <p className="eyebrow">Legal</p>
          <h1 className="mt-4 text-[clamp(2.1rem,4vw,3rem)] font-medium leading-[1.04] tracking-[-0.04em]">
            Privacy Policy
          </h1>
          <p className="mt-4 font-mono text-[10.5px] uppercase tracking-[0.14em] text-[#7c7c77]">
            Last updated 29 November 2026
          </p>

          <p className="mt-8 text-[15.5px] leading-[1.7] text-ink-2">
            ONYX is a pre-release iPhone app. This page describes plainly what the
            current build does with your information. It is a description of the
            software as it exists today, not a promise about future versions.
          </p>

          <div className="mt-12 space-y-10">
            {sections.map((section) => (
              <section key={section.heading}>
                <h2 className="text-[18px] font-medium tracking-[-0.02em]">
                  {section.heading}
                </h2>
                <div className="mt-3 space-y-3">
                  {section.body.map((paragraph) => (
                    <p
                      key={paragraph.slice(0, 40)}
                      className="text-[14.5px] leading-[1.72] text-ink-2"
                    >
                      {paragraph}
                    </p>
                  ))}
                </div>
              </section>
            ))}
          </div>

          <div className="mt-14 rounded-[var(--radius-card)] border border-line bg-white p-6">
            <h2 className="text-[15px] font-medium">Questions or removal</h2>
            <p className="mt-2 text-[14px] leading-[1.65] text-ink-2">
              Open an issue on the{" "}
              <a
                href={projectRepository}
                target="_blank"
                rel="noreferrer noopener"
                className="text-ink underline decoration-line-strong underline-offset-2 hover:decoration-ink"
              >
                project repository
              </a>{" "}
              and the team will respond.
            </p>
          </div>

          <Link
            href="/"
            className="mt-10 inline-flex items-center gap-2 text-[13.5px] font-medium text-ink underline decoration-line-strong decoration-1 underline-offset-4 transition-colors hover:decoration-ink"
          >
            <ArrowLeft size={14} strokeWidth={1.8} />
            Return to the homepage
          </Link>
        </div>
      </main>
    </div>
  );
}
