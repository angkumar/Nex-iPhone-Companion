import { Ambient } from "@/components/Ambient";
import { Reveal } from "@/components/Reveal";
import { WaitlistForm } from "@/components/WaitlistForm";

export function EarlyAccess() {
  return (
    <section id="early-access" className="border-t border-line py-20 md:py-28">
      <div className="container-page">
        <div className="relative isolate grid gap-12 overflow-hidden rounded-[var(--radius-card)] border border-line bg-paper-2 p-6 sm:p-10 lg:grid-cols-[1.05fr_0.95fr] lg:items-center lg:gap-16 lg:p-12">
          <Ambient sparkles={false} className="-z-10" />
          <Reveal>
            <div>
              <p className="eyebrow">Early access</p>
              <h2 className="mt-5 max-w-[420px] text-[clamp(1.95rem,3.6vw,2.9rem)] font-medium leading-[1.05] tracking-[-0.038em]">
                Be among the first to try ONYX.
              </h2>
              <p className="mt-5 max-w-[400px] text-[15px] leading-[1.68] text-ink-2">
                Join the early-access list and we&rsquo;ll write once, when the
                next build is ready.
              </p>
            </div>
          </Reveal>

          <div className="animate-fade rounded-[var(--radius-card)] border border-line bg-white p-6 sm:p-8">
            <h3 className="mb-6 text-[14px] font-medium tracking-[-0.01em]">
              Request access
            </h3>
            <WaitlistForm />
          </div>
        </div>
      </div>
    </section>
  );
}
