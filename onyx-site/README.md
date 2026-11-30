# ONYX — official landing page

The marketing site and early-access list for ONYX, a personal AI assistant for
iPhone. Built as a single, responsive page with a real waitlist endpoint.

## Stack

- Next.js 16 (App Router) + React 19 + TypeScript
- Tailwind CSS 4
- Framer Motion for restrained entrance transitions
- Geist / Geist Mono via `next/font`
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
  api/waitlist/route.ts POST endpoint: validation, rate limit, dedupe
  layout.tsx            Fonts, metadata, theme colour, skip link
  sitemap.ts robots.ts
components/
  Navbar, Hero, FilmButton, DeviceFrame, Problem, NovaSection,
  Features, Philosophy, Privacy, EarlyAccess, WaitlistForm, Footer,
  Reveal, Wordmark
lib/
  site.ts               Site URL, nav, links and screenshot metadata
  waitlist.ts           Server-side store (JSONL + optional webhook mirror)
  ui.ts cx.ts           Shared class strings and helpers
public/
  screens/              Real ONYX screenshots (see below)
  film/                 Placeholder hero film + poster
  og.png                Social sharing image
```

## The waitlist

`POST /api/waitlist` accepts `{ name?, email, source? }`:

- Rejects malformed emails and unknown content types with a useful message.
- Rate limits a client to 6 requests per 10 minutes.
- Normalises the email, ignores duplicates and reports `status: "existing"`
  instead of creating a second row.
- Uses a hidden honeypot field; filled honeypots get a generic success and are
  not stored.
- Appends accepted signups to `data/waitlist.jsonl` (mode `0600`), which is
  gitignored.

The form shows real loading, error and success states. If the write fails, the
API returns `503` and the UI says so — it never reports a success it did not get.

### Production persistence

The default file store works on a normal Node host (VPS, Docker, `next start`).
Vercel's serverless filesystem is read-only, so on Vercel you must set
`WAITLIST_WEBHOOK_URL` to a durable sink. Every stored signup is POSTed there as
`{ email, name, source, createdAt }` with an optional
`Authorization: Bearer $WAITLIST_WEBHOOK_TOKEN`. Point it at a waitlist provider,
a database function, or your own endpoint.

For a provider-backed waitlist, the simplest production swap is to replace
`addToWaitlist()` in `lib/waitlist.ts` with the provider's server SDK call and
keep `route.ts` unchanged. Credentials belong in server-only environment
variables (never `NEXT_PUBLIC_*`) — nothing secret is referenced in client code.

If the file write fails, the request fails loudly:

```
[waitlist] could not persist the submission …
```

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

No screenshot was generated or reconstructed. Planner and Calendar appear as
interface notes rather than screenshots because no capture of those tabs was
available — replace `PlannerVisual` / `CalendarVisual` in
`components/Features.tsx` with real captures when they exist.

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
