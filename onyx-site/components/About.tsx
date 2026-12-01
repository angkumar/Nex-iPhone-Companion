import { Ambient } from "@/components/Ambient";
import { Reveal } from "@/components/Reveal";

export function About() {
  return (
    <section
      id="about"
      className="relative overflow-hidden bg-dark py-20 text-white md:py-28"
    >
      <Ambient tone="dark" />
      <div className="container-page relative">
        <Reveal>
          <p className="font-mono text-[11px] uppercase tracking-[0.18em] text-white/40">
            About
          </p>
        </Reveal>

        <div className="mt-5 grid gap-10 md:grid-cols-[1.05fr_0.95fr] md:gap-16">
          <Reveal delay={0.05}>
            <h2 className="display-2 max-w-[600px] text-white">
              A schedule and a task list, in one place.
            </h2>
          </Reveal>
          <Reveal delay={0.1}>
            <div className="space-y-5 md:pt-2">
              <p className="max-w-[460px] text-[17px] leading-[1.7] text-white/60">
                Assistants can tell you what to do. You still copy the answer
                into your calendar and rewrite it as a task. ONYX keeps the
                conversation and the plan in the same place.
              </p>
              <p className="max-w-[460px] text-[17px] leading-[1.7] text-white/60">
                It is an independent project by Angad Kumar, built natively for
                iPhone, and it is still pre-release.
              </p>
            </div>
          </Reveal>
        </div>
      </div>
    </section>
  );
}
