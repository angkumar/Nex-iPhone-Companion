import { cx } from "@/lib/cx";

/**
 * Slow, monochrome atmosphere behind a section: two drifting light fields plus a
 * few twinkling sparkles borrowed from the ONYX mark.
 *
 * Everything is decorative, pointer-transparent and pure CSS, so it costs no
 * JavaScript and stops entirely under `prefers-reduced-motion`.
 */
export function Ambient({
  tone = "light",
  sparkles = true,
  className,
}: {
  tone?: "light" | "dark";
  sparkles?: boolean;
  className?: string;
}) {
  const dark = tone === "dark";

  return (
    <div
      aria-hidden="true"
      className={cx(
        "pointer-events-none absolute inset-0 overflow-hidden",
        className,
      )}
    >
      <div
        className={cx(
          "ambient-orb ambient-drift-a left-[-14%] top-[-18%] size-[560px] sm:size-[700px]",
          dark ? "ambient-orb-dark" : "ambient-orb-light",
        )}
      />
      <div
        className={cx(
          "ambient-orb ambient-drift-b right-[-18%] top-[8%] size-[600px] sm:size-[780px]",
          dark ? "ambient-orb-dark" : "ambient-orb-light",
        )}
      />

      {sparkles ? (
        <div
          className={cx(
            "absolute inset-0",
            dark ? "text-white/25" : "text-ink/25",
          )}
        >
          {SPARKLES.map((sparkle) => (
            <span
              key={sparkle.id}
              className="ambient-spark"
              style={{
                left: sparkle.left,
                top: sparkle.top,
                animationDelay: sparkle.delay,
              }}
            >
              <svg
                viewBox="594 230 200 200"
                width={sparkle.size}
                height={sparkle.size}
                fill="currentColor"
                aria-hidden="true"
              >
                <path d="M694 230Q710 314 794 330Q710 346 694 430Q678 346 594 330Q678 314 694 230Z" />
              </svg>
            </span>
          ))}
        </div>
      ) : null}
    </div>
  );
}

/** Two dashed rings turning slowly in opposite directions. */
export function Orbit({ className }: { className?: string }) {
  return (
    <div
      aria-hidden="true"
      className={cx(
        "pointer-events-none absolute inset-0 overflow-hidden",
        className,
      )}
    >
      <div className="ambient-orbit ambient-orbit-outer text-ink/35">
        <svg viewBox="0 0 800 800" fill="none" className="size-full">
          <circle
            cx="400"
            cy="400"
            r="338"
            stroke="currentColor"
            strokeWidth="1.2"
            strokeDasharray="2 12"
            strokeLinecap="round"
          />
          <circle cx="400" cy="62" r="3.5" fill="currentColor" />
        </svg>
      </div>
      <div className="ambient-orbit ambient-orbit-inner text-ink/25">
        <svg viewBox="0 0 600 600" fill="none" className="size-full">
          <circle
            cx="300"
            cy="300"
            r="288"
            stroke="currentColor"
            strokeWidth="1.2"
            strokeDasharray="2 10"
            strokeLinecap="round"
          />
          <circle cx="300" cy="12" r="2.5" fill="currentColor" />
        </svg>
      </div>
    </div>
  );
}

const SPARKLES = [
  { id: "a", left: "7%", top: "22%", size: 14, delay: "-0.4s" },
  { id: "b", left: "89%", top: "34%", size: 11, delay: "-3.2s" },
  { id: "c", left: "81%", top: "74%", size: 9, delay: "-5.6s" },
  { id: "d", left: "12%", top: "66%", size: 12, delay: "-2.4s" },
];
