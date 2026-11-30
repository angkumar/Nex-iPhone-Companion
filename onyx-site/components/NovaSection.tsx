import { Check } from "lucide-react";
import { DeviceFrame } from "@/components/DeviceFrame";
import { NovaMark } from "@/components/Wordmark";
import { Reveal } from "@/components/Reveal";

export function NovaSection() {
  return (
    <section id="nova" className="border-t border-line bg-white py-20 md:py-28">
      <div className="container-page">
        <Reveal>
          <p className="eyebrow">Meet Nova</p>
        </Reveal>

        <div className="mt-5 grid gap-6 md:grid-cols-[1.05fr_0.95fr] md:gap-16">
          <Reveal delay={0.05}>
            <h2 className="display-2 max-w-[520px]">
              Less managing.
              <br />
              More doing.
            </h2>
          </Reveal>
          <Reveal delay={0.1}>
            <p className="prose-onyx max-w-[460px] md:pt-2">
              Nova turns everyday requests into organized actions — create
              tasks, move events, and keep your day current through
              conversation.
            </p>
          </Reveal>
        </div>

        <div className="mt-14 grid gap-12 md:mt-20 lg:grid-cols-[1fr_auto] lg:items-stretch lg:gap-16">
          <Reveal className="h-full">
            <div className="flex h-full flex-col rounded-[var(--radius-card)] border border-line bg-paper p-6 sm:p-8">
              <div className="flex items-center justify-between gap-4 border-b border-line pb-4">
                <span className="font-mono text-[10px] uppercase tracking-[0.16em] text-ink-2">
                  Illustrative conversation
                </span>
                <span className="inline-flex items-center gap-2 font-mono text-[10px] uppercase tracking-[0.16em] text-[#7c7c77]">
                  <NovaMark className="size-4" />
                  Nova
                </span>
              </div>

              <div className="mt-7 flex flex-1 flex-col justify-center space-y-4">
                <div className="ml-auto max-w-[92%] rounded-[16px] rounded-br-[6px] bg-ink px-4 py-3.5 text-[14px] leading-[1.55] text-white sm:max-w-[86%]">
                  Schedule a physics study session for tomorrow at 4 PM.
                </div>

                <div className="flex items-start gap-2.5">
                  <NovaMark className="mt-1 size-6" />
                  <div className="max-w-[88%] rounded-[16px] rounded-bl-[6px] border border-line bg-white px-4 py-3.5 text-[14px] leading-[1.55] text-ink">
                    I can help organize that. Your physics study session has been
                    added to your calendar.
                  </div>
                </div>

                <div className="flex items-center gap-2 pl-[34px]">
                  <span className="inline-flex items-center gap-2 rounded-md border border-line bg-white px-2.5 py-1.5 font-mono text-[10.5px] tracking-[0.01em] text-ink-2">
                    <Check size={12} strokeWidth={2.2} className="text-ink" />
                    Event added · Physics study session
                  </span>
                </div>
              </div>

              <p className="mt-8 border-t border-line pt-4 text-[12px] leading-[1.6] text-[#777777]">
                An example. Responses vary with the request.
              </p>
            </div>
          </Reveal>

          <Reveal delay={0.1} className="flex justify-center lg:items-center lg:justify-end">
            <div className="relative">
              <div
                aria-hidden="true"
                className="absolute inset-x-4 bottom-2 h-24 rounded-[50%] bg-[radial-gradient(ellipse_at_center,rgba(17,17,17,0.12),transparent_70%)] blur-xl"
              />
              <DeviceFrame screen="nova" size="lg" className="relative" />
            </div>
          </Reveal>
        </div>

        <p className="mt-10 font-mono text-[10.5px] leading-[1.7] tracking-[0.02em] text-[#7c7c77]">
          Voice conversations require iOS 18 on a physical device.
        </p>
      </div>
    </section>
  );
}
