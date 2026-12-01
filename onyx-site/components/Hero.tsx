import { ArrowDown } from "lucide-react";
import { Ambient } from "@/components/Ambient";
import CursorRingField from "@/components/CursorRingField";
import { HeroShowcase } from "@/components/HeroShowcase";
import { WaitlistForm } from "@/components/WaitlistForm";

export function Hero() {
  return (
    <section id="top" className="relative overflow-hidden pb-16 pt-20 sm:pt-20 md:pb-24 md:pt-24">
      <div
        aria-hidden="true"
        className="hero-grid pointer-events-none absolute inset-x-0 top-0 h-[620px]"
      />
      <div
        aria-hidden="true"
        className="pointer-events-none absolute inset-x-0 top-0 h-[300px] bg-gradient-to-b from-paper via-paper/70 to-transparent"
      />
      <Ambient sparkles={false} />

      {/* Pointer-reactive capsule field, faded out at the hero's edges. */}
      <div
        aria-hidden="true"
        className="pointer-events-none absolute inset-0 opacity-40 [mask-image:linear-gradient(to_bottom,transparent_0%,#000_14%,#000_62%,transparent_100%)]"
      >
        <CursorRingField background="transparent" />
      </div>

      <div className="container-page relative">
        <div className="mx-auto flex max-w-[940px] flex-col items-center text-center">
          <p className="animate-rise inline-flex items-center gap-2 rounded-full border border-line bg-white/70 px-3.5 py-1.5 font-mono text-[11px] uppercase tracking-[0.16em] text-ink-2 backdrop-blur">
            <span className="size-1.5 rounded-full bg-ink" aria-hidden="true" />
            Early access
            <span className="text-[#c3c3bf]" aria-hidden="true">
              /
            </span>
            iPhone
          </p>

          <h1
            className="display-1 animate-rise mt-7 max-w-[860px]"
            style={{ animationDelay: "80ms" }}
          >
            Your day, under control.
          </h1>

          <p
            className="animate-rise mt-6 max-w-[600px] text-balance text-[18px] leading-[1.6] text-ink-2 sm:text-[20px]"
            style={{ animationDelay: "160ms" }}
          >
            A personal assistant for your schedule and tasks. Ask in plain words;
            Nova handles the organizing.
          </p>

          <div
            id="early-access"
            className="animate-rise mt-9 w-full max-w-[580px] scroll-mt-28"
            style={{ animationDelay: "240ms" }}
          >
            <WaitlistForm />
          </div>

          <a
            href="#nova"
            className="animate-rise mt-8 inline-flex items-center gap-1.5 text-[14.5px] font-medium text-ink-2 underline decoration-line-strong underline-offset-4 transition-colors hover:text-ink hover:decoration-ink"
            style={{ animationDelay: "300ms" }}
          >
            See how it works
            <ArrowDown size={14} strokeWidth={1.8} />
          </a>
        </div>

        <HeroShowcase />
      </div>
    </section>
  );
}
