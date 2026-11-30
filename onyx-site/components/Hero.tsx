import { ArrowRight } from "lucide-react";
import { Ambient } from "@/components/Ambient";
import CursorRingField from "@/components/CursorRingField";
import { HeroShowcase } from "@/components/HeroShowcase";
import { buttonPrimary, buttonSecondary } from "@/lib/ui";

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
        className="pointer-events-none absolute inset-0 opacity-70 [mask-image:linear-gradient(to_bottom,transparent_0%,#000_14%,#000_62%,transparent_100%)]"
      >
        <CursorRingField background="transparent" />
      </div>

      <div className="container-page relative">
        <div className="mx-auto flex max-w-[900px] flex-col items-center text-center">
          <p className="animate-rise inline-flex items-center gap-2 rounded-full border border-line bg-white/70 px-3 py-1.5 font-mono text-[10px] uppercase tracking-[0.16em] text-ink-2 backdrop-blur">
            <span className="size-1.5 rounded-full bg-ink" aria-hidden="true" />
            Early access
            <span className="text-[#c3c3bf]" aria-hidden="true">
              /
            </span>
            iPhone
          </p>

          <h1
            className="display-1 animate-rise mt-7 max-w-[820px]"
            style={{ animationDelay: "80ms" }}
          >
            Your day, under control.
          </h1>

          <p
            className="animate-rise mt-6 max-w-[520px] text-balance text-[16px] leading-[1.65] text-ink-2 sm:text-[17.5px]"
            style={{ animationDelay: "160ms" }}
          >
            A personal assistant for your schedule and tasks. Ask in plain words;
            Nova handles the organizing.
          </p>

          <div
            className="animate-rise mt-9 flex w-full flex-col items-center gap-3 sm:w-auto sm:flex-row"
            style={{ animationDelay: "240ms" }}
          >
            <a href="#early-access" className={`${buttonPrimary} w-full sm:w-auto`}>
              Get early access
              <ArrowRight size={15} strokeWidth={1.9} />
            </a>
            <a href="#features" className={`${buttonSecondary} w-full sm:w-auto`}>
              See how it works
            </a>
          </div>
        </div>

        <HeroShowcase />
      </div>
    </section>
  );
}
