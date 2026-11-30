import Link from "next/link";
import { ArrowUpRight } from "lucide-react";
import { Reveal } from "@/components/Reveal";

const items = [
  {
    title: "On your device",
    body: "Events, tasks, conversations and preferences are stored locally with SwiftData.",
  },
  {
    title: "Remote inference",
    body: "Messages, recent conversation, events, open tasks and the current date are sent to a hosted AI provider (Groq) to generate a reply.",
  },
  {
    title: "No accounts yet",
    body: "This pre-release build uses a local demo gate. No cloud sync, no billing.",
  },
  {
    title: "Ongoing work",
    body: "Privacy is ongoing work, not a finished guarantee. ONYX does not claim end-to-end encryption or fully on-device AI.",
  },
];

export function Privacy() {
  return (
    <section id="privacy" className="border-t border-line py-20 md:py-28">
      <div className="container-page grid gap-12 lg:grid-cols-[0.8fr_1.2fr] lg:gap-20">
        <Reveal>
          <div className="lg:sticky lg:top-28">
            <p className="eyebrow">Privacy &amp; trust</p>
            <h2 className="mt-5 max-w-[380px] text-[clamp(1.85rem,3.4vw,2.7rem)] font-medium leading-[1.06] tracking-[-0.035em]">
              Your information deserves thoughtful handling.
            </h2>
            <Link
              href="/privacy"
              className="mt-6 inline-flex items-center gap-1.5 text-[13.5px] font-medium text-ink underline decoration-line-strong decoration-1 underline-offset-4 transition-colors hover:decoration-ink"
            >
              Read the privacy policy
              <ArrowUpRight size={14} strokeWidth={1.8} />
            </Link>
          </div>
        </Reveal>

        <Reveal delay={0.08}>
          <dl className="border-t border-line">
            {items.map((item) => (
              <div
                key={item.title}
                className="grid gap-2 border-b border-line py-6 sm:grid-cols-[168px_1fr] sm:gap-8 sm:py-7"
              >
                <dt className="text-[14px] font-medium tracking-[-0.01em]">
                  {item.title}
                </dt>
                <dd className="text-[14px] leading-[1.68] text-ink-2">
                  {item.body}
                </dd>
              </div>
            ))}
          </dl>

          <p className="mt-6 font-mono text-[10px] uppercase tracking-[0.14em] text-[#7c7c77]">
            SwiftUI · SwiftData · Hosted model inference
          </p>
        </Reveal>
      </div>
    </section>
  );
}
