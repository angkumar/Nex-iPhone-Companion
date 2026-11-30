import { cx } from "@/lib/cx";

/**
 * The ONYX mark: a ring with a sparkle breaking through it.
 *
 * Drawn as a single-colour SVG so it inherits `currentColor`, with the notch cut
 * through the ring (rather than painted) so it reads on paper, white cards and
 * the dark footer alike.
 */
export function NovaMark({ className }: { className?: string }) {
  return (
    <svg
      viewBox="192 192 640 640"
      fill="none"
      className={cx("shrink-0", className)}
      aria-hidden="true"
      focusable="false"
    >
      <mask
        id="onyx-mark-notch"
        maskUnits="userSpaceOnUse"
        x="192"
        y="192"
        width="640"
        height="640"
      >
        <rect x="192" y="192" width="640" height="640" fill="#fff" />
        <circle cx="694" cy="330" r="132" fill="#000" />
      </mask>
      <circle
        cx="512"
        cy="512"
        r="258"
        stroke="currentColor"
        strokeWidth="86"
        mask="url(#onyx-mark-notch)"
      />
      <path
        d="M694 230Q710 314 794 330Q710 346 694 430Q678 346 594 330Q678 314 694 230Z"
        fill="currentColor"
      />
    </svg>
  );
}

export function Wordmark({
  className,
  markClassName = "size-[25px]",
}: {
  className?: string;
  markClassName?: string;
}) {
  return (
    <span className={cx("inline-flex items-center gap-2.5", className)}>
      <NovaMark className={markClassName} />
      <span className="text-[12.5px] font-semibold leading-none tracking-[0.28em] text-ink">
        ONYX
      </span>
    </span>
  );
}
