import Link from "next/link";
import { Wordmark } from "@/components/Wordmark";
import { projectRepository } from "@/lib/site";

const columns = [
  {
    heading: "Product",
    links: [
      { label: "Today", href: "#today" },
      { label: "Nova", href: "#nova" },
      { label: "Planner", href: "#planner" },
      { label: "Calendar", href: "#calendar" },
    ],
  },
  {
    heading: "Company",
    links: [
      { label: "About", href: "#about" },
      { label: "Early access", href: "#early-access" },
      { label: "Privacy Policy", href: "/privacy" },
    ],
  },
  {
    heading: "Contact",
    links: [
      { label: "Project repository", href: projectRepository, external: true },
      { label: "Report an issue", href: `${projectRepository}/issues`, external: true },
    ],
  },
];

export function Footer() {
  return (
    <footer className="border-t border-line">
      <div className="container-page py-14 md:py-16">
        <div className="grid gap-10 sm:grid-cols-2 md:grid-cols-[1.6fr_1fr_1fr_1fr] md:gap-12">
          <div>
            <Wordmark />
            <p className="mt-5 max-w-[250px] text-[13px] leading-[1.65] text-ink-2">
              A personal AI assistant for iPhone. Built natively, in early
              access.
            </p>
          </div>

          {columns.map((column) => (
            <div key={column.heading}>
              <p className="font-mono text-[10px] uppercase tracking-[0.16em] text-ink">
                {column.heading}
              </p>
              <ul className="mt-4 space-y-2.5">
                {column.links.map((link) => {
                  const external = "external" in link && link.external;

                  return (
                    <li key={link.label}>
                      {external ? (
                        <a
                          href={link.href}
                          target="_blank"
                          rel="noreferrer noopener"
                          className="text-[13px] text-ink-2 transition-colors hover:text-ink"
                        >
                          {link.label}
                        </a>
                      ) : (
                        <Link
                          href={link.href}
                          className="text-[13px] text-ink-2 transition-colors hover:text-ink"
                        >
                          {link.label}
                        </Link>
                      )}
                    </li>
                  );
                })}
              </ul>
            </div>
          ))}
        </div>

        <div className="mt-12 flex flex-col gap-4 border-t border-line pt-6 sm:flex-row sm:items-center sm:justify-between">
          <p className="font-mono text-[10px] uppercase tracking-[0.14em] text-[#7c7c77]">
            © 2026 ONYX. All rights reserved.
          </p>
          <p className="font-mono text-[10px] uppercase tracking-[0.14em] text-[#7c7c77]">
            Made for iPhone · Pre-release
          </p>
        </div>
      </div>
    </footer>
  );
}
