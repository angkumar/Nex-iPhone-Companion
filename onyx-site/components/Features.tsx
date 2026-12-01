import { DeviceFrame } from "@/components/DeviceFrame";
import { PlannerScreen, CalendarScreen } from "@/components/AppScreens";
import { Reveal } from "@/components/Reveal";
import { cx } from "@/lib/cx";

const frameClass =
  "relative flex justify-center overflow-hidden rounded-[var(--radius-card)] border border-line bg-paper-2 px-6 py-12 sm:px-10";

function FrameGrid() {
  return (
    <div
      aria-hidden="true"
      className="pointer-events-none absolute inset-0 bg-[linear-gradient(to_right,rgba(17,17,17,0.035)_1px,transparent_1px),linear-gradient(to_bottom,rgba(17,17,17,0.035)_1px,transparent_1px)] [background-size:48px_48px] [mask-image:radial-gradient(80%_70%_at_50%_40%,#000,transparent)]"
    />
  );
}

function TodayVisual() {
  return (
    <div className={frameClass}>
      <FrameGrid />
      <DeviceFrame screen="today" size="sm" className="relative" />
    </div>
  );
}

function PlannerVisual() {
  return (
    <div className={frameClass}>
      <FrameGrid />
      <DeviceFrame size="sm" className="relative">
        <PlannerScreen />
      </DeviceFrame>
    </div>
  );
}

function CalendarVisual() {
  return (
    <div className={frameClass}>
      <FrameGrid />
      <DeviceFrame size="sm" className="relative">
        <CalendarScreen />
      </DeviceFrame>
    </div>
  );
}

const features = [
  {
    slug: "today",
    name: "Today",
    title: "A clear picture of your day.",
    points: [
      "A short summary of the day from Nova",
      "Events with time, category and icon",
      "The tasks that actually need attention",
    ],
    visual: TodayVisual,
    flip: false,
  },
  {
    slug: "planner",
    name: "Planner",
    title: "Tasks that stay in view.",
    points: [
      "Filter by open, today or completed",
      "Priority, category and due date on every task",
      "Notifications for timed tasks",
    ],
    visual: PlannerVisual,
    flip: true,
  },
  {
    slug: "calendar",
    name: "Calendar",
    title: "A schedule you can read at a glance.",
    points: [
      "A month grid that respects your week start",
      "An agenda for whichever day you select",
      "Events added from the date you were looking at",
    ],
    visual: CalendarVisual,
    flip: false,
  },
];

export function Features() {
  return (
    <section id="features" className="border-t border-line py-20 md:py-28">
      <div className="container-page">
        <Reveal>
          <p className="eyebrow">The app</p>
        </Reveal>

        <div className="mt-5 grid gap-6 md:grid-cols-[1.1fr_0.9fr] md:gap-16">
          <Reveal delay={0.05}>
            <h2 className="display-2 max-w-[620px]">
              Today, Planner and Calendar.
            </h2>
          </Reveal>
          <Reveal delay={0.1}>
            <p className="prose-onyx max-w-[440px] md:pt-2">
              Three screens, each with one job, working from the same events and
              tasks.
            </p>
          </Reveal>
        </div>

        <div className="mt-12 md:mt-16">
          {features.map((feature) => {
            const Visual = feature.visual;

            return (
              <article
                key={feature.slug}
                id={feature.slug}
                className="grid scroll-mt-28 items-center gap-10 border-t border-line py-14 md:py-20 lg:grid-cols-2 lg:gap-20"
              >
                <div
                  className={cx(
                    "order-1",
                    feature.flip ? "lg:order-2" : "lg:order-1",
                  )}
                >
                  <Reveal>
                    <p className="eyebrow">{feature.name}</p>
                    <h3 className="mt-4 max-w-[460px] text-[29px] font-medium leading-[1.1] tracking-[-0.032em] sm:text-[35px]">
                      {feature.title}
                    </h3>

                    <ul className="mt-8 max-w-[460px] border-t border-line">
                      {feature.points.map((point) => (
                        <li
                          key={point}
                          className="flex items-start gap-3 border-b border-line py-3.5 text-[15.5px] leading-[1.55] text-ink-2"
                        >
                          <span
                            aria-hidden="true"
                            className="mt-[9px] size-[3px] shrink-0 rounded-full bg-[#b8b8b3]"
                          />
                          {point}
                        </li>
                      ))}
                    </ul>
                  </Reveal>
                </div>

                <div
                  className={cx(
                    "order-2",
                    feature.flip ? "lg:order-1" : "lg:order-2",
                  )}
                >
                  <Reveal delay={0.08}>
                    <Visual />
                  </Reveal>
                </div>
              </article>
            );
          })}
        </div>
      </div>
    </section>
  );
}
