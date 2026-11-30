import Image from "next/image";
import { ChevronLeft, ChevronRight } from "lucide-react";
import { DeviceFrame } from "@/components/DeviceFrame";
import { Reveal } from "@/components/Reveal";
import { cx } from "@/lib/cx";
import { screens } from "@/lib/site";

function VisualCaption({ children }: { children: React.ReactNode }) {
  return (
    <p className="mt-3.5 font-mono text-[10px] uppercase tracking-[0.14em] text-[#7c7c77]">
      {children}
    </p>
  );
}

function TodayVisual() {
  return (
    <div>
      <div className="relative flex justify-center overflow-hidden rounded-[var(--radius-card)] border border-line bg-paper-2 px-6 py-12 sm:px-10">
        <div
          aria-hidden="true"
          className="pointer-events-none absolute inset-0 bg-[linear-gradient(to_right,rgba(17,17,17,0.035)_1px,transparent_1px),linear-gradient(to_bottom,rgba(17,17,17,0.035)_1px,transparent_1px)] [background-size:48px_48px] [mask-image:radial-gradient(80%_70%_at_50%_40%,#000,transparent)]"
        />
        <DeviceFrame screen="today" size="sm" className="relative" />
      </div>
      <VisualCaption>Today · current build</VisualCaption>
    </div>
  );
}

const plannerRows = [
  { label: "Views", value: "Open, Today, Completed" },
  { label: "Each task", value: "Priority, category, due date" },
  { label: "Complete", value: "One tap, with a timestamp" },
  { label: "Remove", value: "Swipe, notification cancelled" },
];

function PlannerVisual() {
  return (
    <div>
      <div className="rounded-[var(--radius-card)] border border-line bg-white p-6 sm:p-8">
        <div className="flex flex-wrap items-center gap-1.5 border-b border-line pb-5">
          {["Open", "Today", "Completed"].map((filter, index) => (
            <span
              key={filter}
              className={cx(
                "rounded-full px-2.5 py-1 font-mono text-[10px] uppercase tracking-[0.1em]",
                index === 0
                  ? "bg-ink text-white"
                  : "border border-line text-ink-2",
              )}
            >
              {filter}
            </span>
          ))}
        </div>

        <dl className="mt-1">
          {plannerRows.map((row) => (
            <div
              key={row.label}
              className="flex items-baseline justify-between gap-6 border-b border-line py-3.5 last:border-b-0"
            >
              <dt className="font-mono text-[9.5px] uppercase tracking-[0.14em] text-[#7c7c77]">
                {row.label}
              </dt>
              <dd className="text-right text-[13px] text-ink">{row.value}</dd>
            </div>
          ))}
        </dl>
      </div>
      <VisualCaption>Planner · interface notes</VisualCaption>
    </div>
  );
}

type CalendarDay = {
  day: number;
  muted?: boolean;
  dot?: boolean;
  selected?: boolean;
};

const calendarDays: CalendarDay[] = [
  { day: 27, muted: true },
  { day: 28, muted: true },
  { day: 29, muted: true },
  { day: 30, muted: true },
  { day: 31, muted: true },
  { day: 1 },
  { day: 2 },
  { day: 3, dot: true },
  { day: 4 },
  { day: 5 },
  { day: 6, dot: true },
  { day: 7 },
  { day: 8 },
  { day: 9 },
  { day: 10 },
  { day: 11 },
  { day: 12 },
  { day: 13, dot: true },
  { day: 14 },
  { day: 15, selected: true },
  { day: 16 },
  { day: 17, dot: true },
  { day: 18 },
  { day: 19 },
  { day: 20 },
  { day: 21 },
  { day: 22, dot: true },
  { day: 23 },
  { day: 24 },
  { day: 25 },
  { day: 26 },
  { day: 27 },
  { day: 28, dot: true },
  { day: 29 },
  { day: 30 },
  { day: 1, muted: true },
  { day: 2, muted: true },
  { day: 3, muted: true },
  { day: 4, muted: true },
  { day: 5, muted: true },
  { day: 6, muted: true },
  { day: 7, muted: true },
];

const calendarFacts = [
  { label: "Grid", value: "42 days, first weekday respected" },
  { label: "Selected day", value: "Agenda below the grid" },
  { label: "New event", value: "Pre-filled with that date" },
];

function CalendarVisual() {
  return (
    <div>
      <div className="rounded-[var(--radius-card)] border border-line bg-white p-6 sm:p-8">
        <div className="flex items-center justify-between border-b border-line pb-4">
          <span className="font-mono text-[10.5px] uppercase tracking-[0.16em] text-ink">
            November
          </span>
          <span className="flex items-center gap-2 text-ink-2">
            <ChevronLeft size={14} strokeWidth={1.7} />
            <span className="h-3 w-px bg-line" aria-hidden="true" />
            <span className="font-mono text-[9.5px] uppercase tracking-[0.12em]">
              Today
            </span>
            <span className="h-3 w-px bg-line" aria-hidden="true" />
            <ChevronRight size={14} strokeWidth={1.7} />
          </span>
        </div>

        <div className="mt-4 grid grid-cols-7 gap-y-1">
          {["S", "M", "T", "W", "T", "F", "S"].map((day, index) => (
            <span
              key={`${day}-${index}`}
              className="text-center font-mono text-[9px] uppercase tracking-[0.1em] text-[#b1b1ac]"
            >
              {day}
            </span>
          ))}

          {calendarDays.map((entry, index) => (
            <span
              key={index}
              className="relative flex h-8 items-center justify-center"
            >
              <span
                className={cx(
                  "grid size-7 place-items-center rounded-full text-[11.5px] tabular-nums",
                  entry.selected
                    ? "bg-ink font-medium text-white"
                    : entry.muted
                      ? "text-[#bcbcb7]"
                      : "text-ink-2",
                )}
              >
                {entry.day}
              </span>
              {entry.dot ? (
                <span
                  aria-hidden="true"
                  className="absolute bottom-0 size-[3px] rounded-full bg-[#8f8f8a]"
                />
              ) : null}
            </span>
          ))}
        </div>

        <dl className="mt-5 grid gap-3 border-t border-line pt-5 sm:grid-cols-3">
          {calendarFacts.map((fact) => (
            <div key={fact.label}>
              <dt className="font-mono text-[9px] uppercase tracking-[0.14em] text-[#7c7c77]">
                {fact.label}
              </dt>
              <dd className="mt-1.5 text-[12px] leading-[1.5] text-ink-2">
                {fact.value}
              </dd>
            </div>
          ))}
        </dl>
      </div>
      <VisualCaption>Calendar · month view, no system-calendar sync</VisualCaption>
    </div>
  );
}

function NovaVisual() {
  const shot = screens.novaDetail;

  return (
    <div>
      <div className="relative overflow-hidden rounded-[var(--radius-card)] border border-line bg-paper-2 px-5 py-8 sm:px-8 sm:py-10">
        <div
          aria-hidden="true"
          className="pointer-events-none absolute inset-0 bg-[linear-gradient(to_right,rgba(17,17,17,0.035)_1px,transparent_1px),linear-gradient(to_bottom,rgba(17,17,17,0.035)_1px,transparent_1px)] [background-size:48px_48px] [mask-image:radial-gradient(80%_70%_at_50%_40%,#000,transparent)]"
        />
        <div className="relative mx-auto w-full max-w-[420px] overflow-hidden rounded-[18px] border border-line bg-white shadow-[0_2px_6px_rgba(17,17,17,0.06),0_34px_70px_-32px_rgba(17,17,17,0.38)]">
          <Image
            src={shot.src}
            alt={shot.alt}
            width={shot.width}
            height={shot.height}
            sizes="(max-width: 1024px) 100vw, 430px"
            className="block h-auto w-full"
          />
        </div>
      </div>
      <VisualCaption>Nova · conversation detail</VisualCaption>
    </div>
  );
}

const features = [
  {
    index: "01",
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
    index: "02",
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
    index: "03",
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
  {
    index: "04",
    slug: "nova-feature",
    name: "Nova",
    title: "An assistant that leaves a trace.",
    points: [
      "Reads every event and open task before replying",
      "Creates, moves and completes through conversation",
      "Asks which entry you meant instead of guessing",
    ],
    visual: NovaVisual,
    flip: true,
  },
];

export function Features() {
  return (
    <section id="features" className="border-t border-line py-20 md:py-28">
      <div className="container-page">
        <Reveal>
          <p className="eyebrow">The product</p>
        </Reveal>

        <div className="mt-5 grid gap-6 md:grid-cols-[1.1fr_0.9fr] md:gap-16">
          <Reveal delay={0.05}>
            <h2 className="display-2 max-w-[600px]">
              Everything you need to organize your day.
            </h2>
          </Reveal>
          <Reveal delay={0.1}>
            <p className="prose-onyx max-w-[420px] md:pt-2">
              Four connected surfaces, built as one app.
            </p>
          </Reveal>
        </div>

        <div className="mt-12 md:mt-16">
          {features.map((feature) => {
            const Visual = feature.visual;

            return (
              <article
                key={feature.index}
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
                    <p className="eyebrow">
                      {feature.index} <span aria-hidden="true">/</span>{" "}
                      {feature.name}
                    </p>
                    <h3 className="mt-4 max-w-[420px] text-[26px] font-medium leading-[1.12] tracking-[-0.032em] sm:text-[31px]">
                      {feature.title}
                    </h3>

                    <ul className="mt-7 max-w-[440px] border-t border-line">
                      {feature.points.map((point) => (
                        <li
                          key={point}
                          className="flex items-start gap-3 border-b border-line py-3 text-[13.5px] leading-[1.55] text-ink-2"
                        >
                          <span
                            aria-hidden="true"
                            className="mt-[8px] size-[3px] shrink-0 rounded-full bg-[#b8b8b3]"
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
