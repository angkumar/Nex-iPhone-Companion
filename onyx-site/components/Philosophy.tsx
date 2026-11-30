import { ArrowDown, ArrowRight } from "lucide-react";
import { Ambient } from "@/components/Ambient";
import { Reveal } from "@/components/Reveal";

const steps = [
  {
    index: "01",
    label: "Your intention",
    body: "A sentence, typed or spoken, in whatever words come naturally.",
  },
  {
    index: "02",
    label: "Nova",
    body: "Reads your schedule and tasks, works out what should change.",
  },
  {
    index: "03",
    label: "Organized action",
    body: "An event or task, written where your day already lives.",
  },
];

function Connector() {
  return (
    <div className="flex items-center justify-center py-4 text-white/25 md:px-6 md:py-0">
      <ArrowDown size={16} strokeWidth={1.4} className="md:hidden" aria-hidden="true" />
      <ArrowRight
        size={16}
        strokeWidth={1.4}
        className="hidden md:block"
        aria-hidden="true"
      />
    </div>
  );
}

export function Philosophy() {
  return (
    <section
      id="about"
      className="relative overflow-hidden bg-dark py-20 text-white md:py-28"
    >
      <Ambient tone="dark" />
      <div className="container-page relative">
        <Reveal>
          <p className="font-mono text-[10.5px] uppercase tracking-[0.18em] text-white/40">
            Why ONYX exists
          </p>
        </Reveal>

        <div className="mt-5 grid gap-10 md:grid-cols-[1.15fr_0.85fr] md:gap-16">
          <Reveal delay={0.05}>
            <h2 className="display-2 max-w-[620px] text-white">
              Not another chatbot. A more useful way to get things done.
            </h2>
          </Reveal>
          <Reveal delay={0.1}>
            <p className="max-w-[440px] text-[15px] leading-[1.7] text-white/55 md:pt-2 md:text-[15.5px]">
              Assistants can tell you what to do. You still copy the answer into
              your calendar and rewrite it as a task. ONYX keeps the
              conversation and the plan in the same place.
            </p>
          </Reveal>
        </div>

        <Reveal delay={0.05}>
          <div className="mt-16 flex flex-col md:mt-20 md:flex-row md:items-stretch">
            {steps.map((step, index) => (
              <div key={step.index} className="contents">
                <div className="flex-1 border-t border-white/10 pt-6 md:pt-7">
                  <span className="font-mono text-[10px] tracking-[0.16em] text-white/30">
                    {step.index}
                  </span>
                  <p className="mt-3 font-mono text-[11px] uppercase tracking-[0.16em] text-white/85">
                    {step.label}
                  </p>
                  <p className="mt-3 max-w-[260px] text-[13.5px] leading-[1.6] text-white/45">
                    {step.body}
                  </p>
                </div>
                {index < steps.length - 1 ? <Connector /> : null}
              </div>
            ))}
          </div>
        </Reveal>
      </div>
    </section>
  );
}
