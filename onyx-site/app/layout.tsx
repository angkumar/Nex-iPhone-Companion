import type { Metadata, Viewport } from "next";
import { Schibsted_Grotesk } from "next/font/google";
import { Analytics } from "@vercel/analytics/next";
import { siteDescription, siteName, siteUrl } from "@/lib/site";
import "./globals.css";

/**
 * One family for every word on the page. A grotesk with squarer bowls, wider
 * apertures and a single-storey-ish `g`, so the type reads as chosen rather than
 * inherited from a starter template. The `font-mono` utility resolves to the
 * same face on purpose: there is no second typeface on this site.
 */
const onyxSans = Schibsted_Grotesk({
  subsets: ["latin"],
  variable: "--font-onyx",
  display: "swap",
});

const title = "ONYX — Your day, under control.";

export const metadata: Metadata = {
  metadataBase: new URL(siteUrl),
  title: {
    default: title,
    template: "%s — ONYX",
  },
  description: siteDescription,
  applicationName: siteName,
  keywords: [
    "ONYX",
    "personal AI assistant",
    "iPhone planner",
    "AI calendar",
    "task management",
    "Nova assistant",
  ],
  authors: [{ name: "ONYX" }],
  alternates: { canonical: "/" },
  openGraph: {
    type: "website",
    siteName,
    title,
    description: siteDescription,
    url: "/",
    locale: "en_US",
    images: [
      {
        url: "/og.png",
        width: 1200,
        height: 630,
        alt: "ONYX — Your day, under control.",
      },
    ],
  },
  twitter: {
    card: "summary_large_image",
    title,
    description: siteDescription,
    images: ["/og.png"],
  },
  robots: {
    index: true,
    follow: true,
  },
};

export const viewport: Viewport = {
  width: "device-width",
  initialScale: 1,
  themeColor: "#f8f8f7",
  colorScheme: "light",
};

export default function RootLayout({
  children,
}: Readonly<{ children: React.ReactNode }>) {
  return (
    <html lang="en" className={onyxSans.variable}>
      <body className="bg-paper font-sans text-ink antialiased">
        <a
          href="#main"
          className="sr-only focus:not-sr-only focus:fixed focus:left-4 focus:top-4 focus:z-[100] focus:rounded-md focus:bg-ink focus:px-4 focus:py-2 focus:text-sm focus:text-white"
        >
          Skip to content
        </a>
        {children}
        <Analytics />
      </body>
    </html>
  );
}
