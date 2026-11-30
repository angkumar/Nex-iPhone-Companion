"use client";

import { useEffect, useState } from "react";
import { DeviceFrame } from "@/components/DeviceFrame";
import { Orbit } from "@/components/Ambient";
import { screens } from "@/lib/site";

type ScreenKey = keyof typeof screens;

/**
 * Three phones drift around the hero as a slow carousel. A frame always keeps
 * the tilt of the slot it lands in — left -8°, centre upright, right +7° — so
 * the original angles hold while the screens take turns up front.
 *
 * Slot movement is plain CSS so the phones are already seated on the first
 * paint (no measurement, no hydration flash) and the offsets scale with the
 * phone's own width at every breakpoint.
 */
const SLIDES: { id: string; screen: ScreenKey; slot: number; priority?: boolean }[] = [
  { id: "nova", screen: "nova", slot: 0 },
  { id: "today", screen: "today", slot: 1, priority: true },
  { id: "today-next", screen: "today", slot: 2 },
];

const SLOT_CLASS = [
  // Left: tilted back, sitting a touch lower. On phones only the centre shows.
  "z-10 scale-95 opacity-0 lg:-translate-x-[111%] lg:translate-y-[28px] lg:-rotate-[8deg] lg:scale-[0.78] lg:opacity-90",
  // Centre: upright and full size.
  "z-30 translate-x-0 translate-y-0 rotate-0 scale-100 opacity-100",
  // Right: tilted forward, a touch lower.
  "z-20 scale-95 opacity-0 lg:translate-x-[111%] lg:translate-y-[14px] lg:rotate-[7deg] lg:scale-[0.78] lg:opacity-95",
];

const CYCLE_MS = 4200;

export function HeroShowcase() {
  const [tick, setTick] = useState(0);

  useEffect(() => {
    if (window.matchMedia("(prefers-reduced-motion: reduce)").matches) return;

    const id = window.setInterval(() => setTick((n) => n + 1), CYCLE_MS);
    return () => window.clearInterval(id);
  }, []);

  return (
    <div className="animate-rise relative mx-auto mt-14 flex w-full max-w-[1020px] items-center justify-center md:mt-20">
      <Orbit />
      <div
        aria-hidden="true"
        className="animate-breathe absolute inset-x-[16%] bottom-[6%] h-[52%] rounded-[50%] bg-[radial-gradient(ellipse_at_center,rgba(17,17,17,0.10),transparent_70%)] blur-2xl"
      />

      {/* Reserves the centre phone's footprint so the stage has its own height. */}
      <div
        aria-hidden="true"
        className="h-[560px] w-[266px] sm:h-[635px] sm:w-[300px] md:h-[675px] md:w-[318px]"
      />

      {SLIDES.map((slide) => {
        const slot = (((slide.slot - tick) % 3) + 3) % 3;

        return (
          <div
            key={slide.id}
            className="pointer-events-none absolute inset-0 flex items-center justify-center"
          >
            <div
              className={`transition-[translate,rotate,scale,opacity] duration-[1150ms] ease-[cubic-bezier(0.22,1,0.36,1)] motion-reduce:transition-none ${SLOT_CLASS[slot]}`}
            >
              <DeviceFrame screen={slide.screen} size="lg" priority={slide.priority} />
            </div>
          </div>
        );
      })}
    </div>
  );
}
