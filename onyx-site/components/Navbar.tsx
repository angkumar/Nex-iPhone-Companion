"use client";

import { useEffect, useState } from "react";
import { Menu, X } from "lucide-react";
import { cx } from "@/lib/cx";
import { navLinks } from "@/lib/site";
import { buttonNav } from "@/lib/ui";
import { Wordmark } from "@/components/Wordmark";

export function Navbar() {
  const [scrolled, setScrolled] = useState(false);
  const [open, setOpen] = useState(false);

  useEffect(() => {
    const onScroll = () => setScrolled(window.scrollY > 8);
    onScroll();
    window.addEventListener("scroll", onScroll, { passive: true });
    return () => window.removeEventListener("scroll", onScroll);
  }, []);

  useEffect(() => {
    if (!open) return;

    const onKeyDown = (event: KeyboardEvent) => {
      if (event.key === "Escape") setOpen(false);
    };

    const previousOverflow = document.body.style.overflow;
    document.body.style.overflow = "hidden";
    window.addEventListener("keydown", onKeyDown);

    return () => {
      document.body.style.overflow = previousOverflow;
      window.removeEventListener("keydown", onKeyDown);
    };
  }, [open]);

  return (
    <header
      className={cx(
        "fixed inset-x-0 top-0 z-50 transition-colors duration-300",
        scrolled || open
          ? "border-b border-line bg-paper/95 backdrop-blur-md supports-[backdrop-filter]:bg-paper/90"
          : "border-b border-transparent bg-paper/0",
      )}
    >
      <div className="container-page flex h-16 items-center justify-between gap-6 md:h-[74px]">
        <a
          href="#top"
          className="rounded-sm transition-opacity hover:opacity-70"
          aria-label="ONYX — back to top"
        >
          <Wordmark />
        </a>

        <nav aria-label="Primary" className="hidden items-center gap-9 md:flex">
          {navLinks.map((link) => (
            <a
              key={link.href}
              href={link.href}
              className="text-[13.5px] text-ink-2 transition-colors duration-200 hover:text-ink"
            >
              {link.label}
            </a>
          ))}
        </nav>

        <div className="hidden md:block">
          <a href="#early-access" className={buttonNav}>
            Early access
          </a>
        </div>

        <button
          type="button"
          onClick={() => setOpen((value) => !value)}
          aria-expanded={open}
          aria-controls="mobile-navigation"
          aria-label={open ? "Close menu" : "Open menu"}
          className="-mr-1.5 grid size-10 place-items-center rounded-md text-ink transition-colors hover:bg-paper-2 md:hidden"
        >
          {open ? <X size={18} strokeWidth={1.6} /> : <Menu size={18} strokeWidth={1.6} />}
        </button>
      </div>

      {open ? (
        <div
          id="mobile-navigation"
          className="fixed inset-x-0 bottom-0 top-16 z-40 overflow-y-auto border-t border-line bg-paper px-6 pb-10 pt-2 md:hidden"
        >
          <nav aria-label="Mobile" className="flex flex-col">
            {navLinks.map((link) => (
              <a
                key={link.href}
                href={link.href}
                onClick={() => setOpen(false)}
                className="border-b border-line py-4 text-[15px] text-ink"
              >
                {link.label}
              </a>
            ))}
            <a
              href="#early-access"
              onClick={() => setOpen(false)}
              className={cx(buttonNav, "mt-6 h-11 w-full text-[14px]")}
            >
              Get early access
            </a>
          </nav>
        </div>
      ) : null}
    </header>
  );
}
