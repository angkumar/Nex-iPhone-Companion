import Image from "next/image";
import { cx } from "@/lib/cx";
import { screens } from "@/lib/site";

type DeviceSize = "sm" | "lg";

const frame: Record<DeviceSize, { width: string; outer: string; bezel: string; screen: string }> = {
  sm: {
    width: "w-[228px] sm:w-[244px]",
    outer: "rounded-[42px] p-[3px]",
    bezel: "rounded-[39px] p-[6px]",
    screen: "rounded-[33px]",
  },
  lg: {
    width: "w-[266px] sm:w-[300px] md:w-[318px]",
    outer: "rounded-[54px] p-[3.5px]",
    bezel: "rounded-[50px] p-[7px]",
    screen: "rounded-[43px]",
  },
};

export function DeviceFrame({
  screen,
  size = "lg",
  className,
  priority = false,
  children,
}: {
  /** A capture from `screens`, or pass `children` to draw a screen instead. */
  screen?: keyof typeof screens;
  size?: DeviceSize;
  className?: string;
  priority?: boolean;
  children?: React.ReactNode;
}) {
  const shot = screen ? screens[screen] : null;
  const sizing = frame[size];

  return (
    <div className={cx("relative shrink-0", sizing.width, className)}>
      <span
        aria-hidden="true"
        className="absolute -left-[2px] top-[17%] h-[24px] w-[2.5px] rounded-l-[2px] bg-[#1d1d1d]"
      />
      <span
        aria-hidden="true"
        className="absolute -left-[2px] top-[25%] h-[42px] w-[2.5px] rounded-l-[2px] bg-[#1d1d1d]"
      />
      <span
        aria-hidden="true"
        className="absolute -left-[2px] top-[35%] h-[42px] w-[2.5px] rounded-l-[2px] bg-[#1d1d1d]"
      />
      <span
        aria-hidden="true"
        className="absolute -right-[2px] top-[28%] h-[62px] w-[2.5px] rounded-r-[2px] bg-[#1d1d1d]"
      />

      <div
        className={cx(
          "relative bg-[linear-gradient(145deg,#4a4a48_0%,#151515_16%,#000000_52%,#1a1a1a_86%,#3d3d3b_100%)]",
          "shadow-[0_1px_0_rgba(255,255,255,0.22)_inset,0_2px_6px_rgba(17,17,17,0.18),0_40px_80px_-28px_rgba(17,17,17,0.42)]",
          sizing.outer,
        )}
      >
        <div className={cx("bg-[#040404] ring-1 ring-white/[0.07]", sizing.bezel)}>
          <div
            className={cx(
              "relative overflow-hidden bg-white ring-1 ring-black/10",
              sizing.screen,
            )}
          >
            {children ??
              (shot ? (
                <Image
                  src={shot.src}
                  alt={shot.alt}
                  width={shot.width}
                  height={shot.height}
                  priority={priority}
                  sizes={size === "lg" ? "(max-width: 640px) 266px, 320px" : "244px"}
                  className="block h-auto w-full"
                />
              ) : null)}
          </div>
        </div>
      </div>
    </div>
  );
}
