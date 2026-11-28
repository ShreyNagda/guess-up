"use client";

import React from "react";
import Link from "next/link";
import { ThemeToggle } from "../ui/ThemeToggle";
import { INSTAGRAM_URL, PLAY_STORE_WEB_URL } from "@/lib/config";

export function Footer() {
  return (
    <footer className="py-8 sm:py-10 border-t border-brand-border/40 text-xs text-brand-muted bg-transparent transition-colors duration-300">
      <div className="max-w-6xl mx-auto px-4 sm:px-6 flex flex-col md:flex-row items-center justify-between gap-5 text-center md:text-left">
        <div className="flex flex-col sm:flex-row items-center gap-1.5 sm:gap-2">
          <Link
            href="/"
            aria-label="Bujho Home"
            className="font-lilita text-2xl text-brand-text uppercase tracking-tight hover:opacity-90"
          >
            BUJHO
          </Link>
          <span className="hidden sm:inline text-brand-border" aria-hidden="true">
            |
          </span>
          <p className="font-manrope text-brand-muted font-bold text-xs m-0">
            Made with ☕ by an Indie Dev in India • 100% Free &amp; Offline
          </p>
        </div>

        <nav
          aria-label="Footer Navigation"
          className="flex flex-wrap items-center justify-center gap-x-4 gap-y-2 font-manrope font-extrabold text-xs"
        >
          <a
            href={PLAY_STORE_WEB_URL}
            target="_blank"
            rel="noopener noreferrer"
            className="text-brand-primary hover:underline py-1"
          >
            Google Play
          </a>
          <span aria-hidden="true">·</span>
          <Link
            href="/privacy"
            className="hover:text-brand-text transition-colors py-1"
          >
            Privacy Policy
          </Link>
          <span aria-hidden="true">·</span>
          <a
            href="mailto:shreynagda2714@gmail.com"
            className="hover:text-brand-text transition-colors py-1"
          >
            Contact
          </a>
          <span aria-hidden="true">·</span>
          <a
            href={INSTAGRAM_URL}
            target="_blank"
            rel="noopener noreferrer"
            className="hover:text-brand-text transition-colors py-1"
          >
            Instagram
          </a>
        </nav>

        <div className="flex items-center gap-3 font-manrope font-bold text-xs">
          <ThemeToggle />
          <small className="text-xs">
            © {new Date().getFullYear()} Bujho. All rights reserved.
          </small>
        </div>
      </div>
    </footer>
  );
}

export default Footer;
