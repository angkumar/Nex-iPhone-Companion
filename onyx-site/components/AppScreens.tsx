import {
  CalendarDays,
  ChevronLeft,
  ChevronRight,
  ListChecks,
  Plus,
  SlidersHorizontal,
  Sparkles,
  Sun,
} from "lucide-react";
import { NovaMark } from "@/components/Wordmark";
import { cx } from "@/lib/cx";

/**
 * Planner and Calendar screens, drawn to match the shipped UI at phone scale so
 * the feature sections show the real screens rather than a list of notes.
 */

function StatusBar() {
  return (
    <div className="relative flex shrink-0 items-center justify-between px-4 pb-1 pt-2.5">
      <span className="text-[7px] font-semibold tracking-[-0.01em]">1:10</span>
      <span
        aria-hidden="true"
        className="absolute left-1/2 top-1.5 h-3.5 w-[46px] -translate-x-1/2 rounded-full bg-[#0a0a0a]"
      />
      <span className="flex items-center gap-[3px]" aria-hidden="true">
        <span className="flex items-end gap-[1.5px]">
          <span className="h-[3px] w-[2px] rounded-[1px] bg-ink" />
          <span className="h-[4px] w-[2px] rounded-[1px] bg-ink" />
          <span className="h-[5px] w-[2px] rounded-[1px] bg-ink" />
          <span className="h-[6px] w-[2px] rounded-[1px] bg-ink" />
        </span>
        <span className="ml-[2px] rounded-[2px] bg-ink px-[3px] py-[1px] text-[5px] font-semibold leading-none text-white">
          78
        </span>
      </span>
    </div>
  );
}

const tabs = [
  { label: "Today", Icon: Sun },
  { label: "Buddy", Icon: Sparkles },
  { label: "Planner", Icon: ListChecks },
  { label: "Calendar", Icon: CalendarDays },
  { label: "Settings", Icon: SlidersHorizontal },
];

function TabBar({ active }: { active: string }) {
  return (
    <div className="mt-auto flex shrink-0 items-center gap-0.5 border-t border-line bg-white/90 px-2 pb-2 pt-1.5">
      {tabs.map(({ label, Icon }) => {
        const selected = label === active;

        return (
          <div
            key={label}
            className={cx(
              "flex flex-1 flex-col items-center gap-[2px]",
              selected ? "text-ink" : "text-[#a6a6a1]",
            )}
          >
            <span
              className={cx(
                "grid h-[18px] w-[30px] place-items-center rounded-full",
                selected && "bg-paper-2",
              )}
            >
              <Icon size={10} strokeWidth={1.9} />
            </span>
            <span className="text-[5px] font-medium leading-none">{label}</span>
          </div>
        );
      })}
    </div>
  );
}

const plannerTasks = [
  { title: "Read 30 pages of why we sleep", meta: "Personal · Nov 28", priority: "Medium" },
  { title: "Set up the tree", meta: "Home · Nov 30", priority: "Medium" },
  { title: "Finish physics problem set", meta: "School · Dec 1", priority: "High" },
  { title: "Book dentist appointment", meta: "Health · Dec 3", priority: "Low" },
  { title: "Send rent receipt to landlord", meta: "Personal · Dec 4", priority: "Low" },
  { title: "Plan weekend hike with Maya", meta: "Social · Dec 6", priority: "Medium" },
  { title: "Renew gym membership", meta: "Health · Dec 7", priority: "Low" },
  { title: "Reply to Prof. Rao about the project", meta: "School · Dec 8", priority: "High" },
];

export function PlannerScreen() {
  return (
    <div className="flex aspect-[626/1378] w-full flex-col bg-paper">
      <StatusBar />

      <div className="flex shrink-0 items-start justify-between px-4 pt-3">
        <div>
          <p className="text-[15px] font-semibold leading-none tracking-[-0.02em]">
            Planner
          </p>
          <p className="mt-1.5 text-[7.5px] leading-none text-ink-2">
            Small steps, steady momentum.
          </p>
        </div>
        <Plus size={12} strokeWidth={2} className="mt-0.5 text-ink" />
      </div>

      <div className="mt-3 flex shrink-0 items-center gap-1.5 px-4">
        {["Open", "Today", "Completed"].map((filter, index) => (
          <span
            key={filter}
            className={cx(
              "rounded-full px-2.5 py-[3px] text-[6.5px] font-semibold leading-none",
              index === 0
                ? "bg-ink text-white"
                : "border border-line bg-white text-ink-2",
            )}
          >
            {filter}
          </span>
        ))}
      </div>

      <div className="mt-3 flex flex-col gap-[6px] px-4">
        {plannerTasks.map((task) => (
          <div
            key={task.title}
            className="flex items-center gap-2 rounded-[7px] border border-line bg-white px-2.5 py-2"
          >
            <span
              aria-hidden="true"
              className="size-[11px] shrink-0 rounded-full border border-[#cfcfcb]"
            />
            <div className="min-w-0 flex-1">
              <p className="truncate text-[7.5px] font-semibold leading-tight tracking-[-0.01em]">
                {task.title}
              </p>
              <p className="mt-[2px] text-[6px] leading-none text-ink-2">
                {task.meta}
              </p>
            </div>
            <span
              className={cx(
                "shrink-0 rounded-full px-1.5 py-[2px] text-[5px] font-bold uppercase leading-none tracking-[0.08em]",
                task.priority === "High"
                  ? "bg-ink text-white"
                  : "bg-paper-2 text-ink-2",
              )}
            >
              {task.priority}
            </span>
          </div>
        ))}
      </div>

      <TabBar active="Planner" />
    </div>
  );
}

const calendarDays: { day: number; muted?: boolean; dot?: boolean; selected?: boolean }[] = [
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
  { day: 15 },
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
  { day: 29, selected: true },
  { day: 30 },
  { day: 1, muted: true },
  { day: 2, muted: true },
  { day: 3, muted: true },
  { day: 4, muted: true },
  { day: 5, muted: true },
  { day: 6, muted: true },
  { day: 7, muted: true },
  { day: 8, muted: true },
  { day: 9, muted: true },
  { day: 10, muted: true },
  { day: 11, muted: true },
  { day: 12, muted: true },
];

const calendarEvents = [
  { title: "Meeting with Drake", category: "Other", time: "9:00 AM" },
  { title: "Study physics", category: "School", time: "11:00 AM" },
  { title: "Meeting", category: "Personal", time: "2:00 PM" },
  { title: "Gym session", category: "Health", time: "6:00 PM" },
];

export function CalendarScreen() {
  return (
    <div className="flex aspect-[626/1378] w-full flex-col bg-paper">
      <StatusBar />

      <div className="flex shrink-0 items-start justify-between px-4 pt-3">
        <div>
          <p className="text-[15px] font-semibold leading-none tracking-[-0.02em]">
            Calendar
          </p>
          <p className="mt-1.5 text-[7.5px] leading-none text-ink-2">
            Your time, at a glance.
          </p>
        </div>
        <span className="rounded-full border border-line bg-white px-2 py-[3px] text-[6.5px] font-semibold leading-none">
          Today
        </span>
      </div>

      <div className="mx-4 mt-3 rounded-[9px] border border-line bg-white p-2.5">
        <div className="flex items-center justify-between">
          <ChevronLeft size={8} strokeWidth={2} className="text-ink" />
          <span className="text-[7.5px] font-semibold leading-none">
            November 2026
          </span>
          <ChevronRight size={8} strokeWidth={2} className="text-ink" />
        </div>

        <div className="mt-2 grid grid-cols-7">
          {["S", "M", "T", "W", "T", "F", "S"].map((day, index) => (
            <span
              key={`${day}-${index}`}
              className="text-center text-[5px] font-bold leading-none text-ink-2"
            >
              {day}
            </span>
          ))}
        </div>

        <div className="mt-1.5 grid grid-cols-7 gap-y-[2px]">
          {calendarDays.map((entry, index) => (
            <span key={index} className="flex justify-center">
              <span
                className={cx(
                  "relative flex size-[15px] items-center justify-center rounded-[4px] text-[6px] tabular-nums",
                  entry.selected
                    ? "bg-ink font-bold text-white"
                    : entry.muted
                      ? "text-[#bdbdb8]"
                      : "text-ink",
                )}
              >
                {entry.day}
                {entry.dot ? (
                  <span
                    aria-hidden="true"
                    className={cx(
                      "absolute bottom-[1px] size-[1.5px] rounded-full",
                      entry.selected ? "bg-white" : "bg-ink",
                    )}
                  />
                ) : null}
              </span>
            </span>
          ))}
        </div>
      </div>

      <div className="mx-4 mt-3 flex items-center justify-between">
        <span className="text-[8px] font-semibold leading-none">
          Sunday, Nov 29
        </span>
        <span className="grid size-[15px] place-items-center rounded-full border border-line bg-white">
          <Plus size={7} strokeWidth={2.2} />
        </span>
      </div>

      <div className="mx-4 mt-2 flex flex-col gap-[6px]">
        {calendarEvents.map((event) => (
          <div
            key={event.title}
            className="flex items-center gap-2 rounded-[7px] border border-line bg-white px-2.5 py-2"
          >
            <span
              aria-hidden="true"
              className="h-4 w-[2px] shrink-0 rounded-[1px] bg-ink"
            />
            <div className="min-w-0 flex-1">
              <p className="truncate text-[7.5px] font-semibold leading-tight tracking-[-0.01em]">
                {event.title}
              </p>
              <p className="mt-[2px] flex items-center gap-1 text-[6px] leading-none text-ink-2">
                <NovaMark className="size-[5px]" />
                {event.category}
              </p>
            </div>
            <span className="shrink-0 text-[6px] font-medium tabular-nums leading-none text-ink-2">
              {event.time}
            </span>
          </div>
        ))}
      </div>

      <TabBar active="Calendar" />
    </div>
  );
}
