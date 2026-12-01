# ONYX — official landing page

The marketing site and early-access list for ONYX, a personal AI assistant for
iPhone. Built as a single, responsive page with the request-access form in the
hero and a real waitlist endpoint behind it.

## Stack

- Next.js 16 (App Router) + React 19 + TypeScript
- Tailwind CSS 4
- Framer Motion for restrained entrance transitions
- Schibsted Grotesk via `next/font` (one family for all text, including labels)
- Lucide icons

## Run

```bash
cd onyx-site
bun install
bun run dev        # http://127.0.0.1:3000
bun run build      # production build
bun run typecheck  # tsc --noEmit
```

Copy `.env.example` to `.env.local` before deploying, and set
`NEXT_PUBLIC_SITE_URL` to the real origin so canonical links, Open Graph tags,
`sitemap.xml` and `robots.txt` point at the right host.

## Structure

```
app/
  page.tsx              Section order for the landing page
  privacy/page.tsx      Plain-language privacy policy
  layout.tsx            Fonts, metadata, theme colour, skip link
  sitemap.ts robots.ts
components/
  Navbar, Hero, HeroShowcase, DeviceFrame, AppScreens, NovaSection,
  Features, Privacy, About, WaitlistForm, Footer, Reveal, Wordmark
lib/
  site.ts               Site URL, nav, Formspree ID, screenshot metadata
  ui.ts cx.ts           Shared class strings and helpers
public/
  screens/              Real ONYX screenshots (see below)
  film/                 Placeholder hero film + poster
  og.png                Social sharing image
```

## The early-access form

The hero form submits straight to Formspree with `@formspree/react`, so there is
no server route, database or mail credential to run:

- `formspreeFormId` in `lib/site.ts` holds the form ID (`xaeogvqa`). Change it
there if the form is replaced.
- `components/WaitlistForm.tsx` calls `useForm()`, shows field and form errors
from `state.errors` (technical codes are mapped to plain copy), ignores double
submits, and renders its own success card.
- Spam: Formspree's `_gotcha` honeypot is submitted in a `hidden` field, so it
stays out of layout, tab order and the accessibility tree while Formspree's
filtering still sees it.
- Every submission carries `source: "ONYX landing page"` so entries are labelled
in the dashboard.

Submissions and notification emails are handled by Formspree; the site holds no
credentials and needs no environment variables for the form. If Formspree cannot
be reached the form says so rather than reporting a success it did not get.

## Screenshots and brand assets

There is no logo file in the iOS repository, so the wordmark uses the same
monochrome four-point star that ONYX shows as Nova's avatar. The screenshots in
`public/screens/` are genuine captures from the current build, cropped out of the
provided device mockups (which carried a `screenstage.io` watermark) and framed
with CSS instead:

| File | Source |
| --- | --- |
| `onyx-today.png` | Today tab of the current ONYX build |
| `onyx-nova.png` | Nova voice conversation |
| `onyx-nova-detail.png` | Detail crop of the same conversation |

`components/AppScreens.tsx` draws the Planner and Calendar screens in code, to
the same scale and type as the shipped tabs, because no capture of those tabs
existed. They are renderings of the UI, not camera-roll screenshots — swap in
real captures (add entries to `screens` in `lib/site.ts` and pass them to
`DeviceFrame`) once they exist.

`public/og.png` is a 1200×630 social card rendered from the same palette and type
scale as the site. Re-export it if the positioning line changes.

`public/film/onyx-film.mp4` is a labelled placeholder: a branded title slate over
the real Today screen with a slow push-in, used by the hero's "Watch the film"
dialog (rendered in a portal, with Escape/backdrop close and focus return). Swap
it for real product footage at the same path; the poster sits beside it.

## Content accuracy

Copy follows the project README rather than marketing convention:

- ONYX is pre-release, with a local demo gate rather than real authentication.
- Core planning records are local SwiftData; Nova requests are processed by
  Groq, so they leave the device.
- No claim of end-to-end encryption, fully on-device AI, sync, billing, App Store
  availability, customers, testimonials, partners or funding.
- The Nova conversation in the page is explicitly labelled illustrative.

## Accessibility and performance

- Semantic landmarks, one `h1`, descriptive image alt text, skip link.
- Visible focus styles, labelled form fields, `aria-live` status regions.
- `prefers-reduced-motion` disables scroll reveals and eases transitions to zero.
- Screenshots are served through `next/image` with explicit dimensions (no layout
  shift), AVIF/WebP where supported; the film uses `preload="metadata"` so it is
  not downloaded until opened.
- Only the navbar, film dialog, reveal wrapper and form ship client JavaScript.
