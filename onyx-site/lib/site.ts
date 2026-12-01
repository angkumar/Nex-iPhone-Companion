export const siteUrl = (
  process.env.NEXT_PUBLIC_SITE_URL?.trim() || "http://localhost:3000"
).replace(/\/$/, "");

export const siteName = "ONYX";

export const siteDescription =
  "ONYX is a personal AI assistant for iPhone. Organize your schedule, manage your tasks, and turn everyday intentions into action with Nova.";

export const navLinks = [
  { label: "Nova", href: "#nova" },
  { label: "Features", href: "#features" },
  { label: "About", href: "#about" },
] as const;

export const footerLinks = [
  { label: "Today", href: "#today" },
  { label: "Nova", href: "#nova" },
  { label: "Planner", href: "#features" },
  { label: "Calendar", href: "#features" },
] as const;

export const projectRepository =
  "https://github.com/angkumar/Nex-iPhone-Companion";

/** Formspree form ID behind the hero's early-access form. */
export const formspreeFormId = "xaeogvqa";

/** Screens are real captures from the current ONYX build. */
export const screens = {
  today: {
    src: "/screens/onyx-today.png",
    width: 626,
    height: 1378,
    alt: "The ONYX Today screen showing a greeting, Nova's daily summary, three events and two tasks that need attention.",
  },
  nova: {
    src: "/screens/onyx-nova.png",
    width: 626,
    height: 1378,
    alt: "A spoken Nova conversation in ONYX, with the user asking for a meeting and Nova confirming the event was added.",
  },
  novaDetail: {
    src: "/screens/onyx-nova-detail.png",
    width: 626,
    height: 680,
    alt: "Detail of a Nova conversation: the assistant asks a clarifying question, then confirms the created event.",
  },
} as const;
