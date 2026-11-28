"use client";

import React from "react";
import Link from "next/link";
import Image from "next/image";
import { ThemeToggle } from "../ui/ThemeToggle";
import { PLAY_STORE_WEB_URL } from "@/lib/config";

export function Navbar() {
  const handleAnchorClick = (
    e: React.MouseEvent<HTMLAnchorElement>,
    href: string,
  ) => {
    if (href.startsWith("#")) {
      e.preventDefault();
      const targetId = href.replace("#", "");
      const target = document.getElementById(targetId);
      if (target) {
        target.scrollIntoView({ behavior: "smooth" });
        window.history.pushState(null, "", href);
      }
    }
  };

  return (
    <header className="sticky top-0 z-50 w-full bg-brand-surface/90 backdrop-blur-md border-b border-brand-border py-2 sm:py-2.5 transition-colors duration-300">
      <nav
        aria-label="Main Navigation"
        className="max-w-6xl mx-auto px-3.5 sm:px-6 h-11 flex items-center justify-between gap-2 sm:gap-3"
      >
        {/* Left: BUJHO logo brand link */}
        <Link
          href="/"
          aria-label="Bujho Home - The Desi Charades Game"
          className="flex items-center gap-1.5 sm:gap-2 group shrink-0"
        >
          <Image
            src="/images/bujho-icon.png"
            alt="Bujho Desi Charades App Icon"
            width={32}
            height={32}
            className="w-7 h-7 sm:w-8 sm:h-8 rounded-full object-contain shadow-xs group-hover:scale-105 transition-transform border border-brand-border"
            priority
          />
          <span className="font-lilita text-xl sm:text-3xl text-brand-text tracking-tight uppercase">
            BUJHO
          </span>
          <span className="hidden md:inline-block ml-1 px-2.5 py-0.5 rounded-full bg-emerald-500/10 border border-emerald-500/25 text-emerald-500 text-[10px] sm:text-xs font-extrabold tracking-wide select-none uppercase">
            Live
          </span>
        </Link>

        {/* Center: Quick navigation links with smooth scrolling */}
        <div className="hidden lg:flex items-center gap-6 font-manrope text-xs font-extrabold uppercase tracking-wider text-brand-muted">
          <Link
            href="#how-to-play"
            onClick={(e) => handleAnchorClick(e, "#how-to-play")}
            className="hover:text-brand-text transition-colors cursor-pointer"
          >
            How to Play
          </Link>
          <Link
            href="#decks"
            onClick={(e) => handleAnchorClick(e, "#decks")}
            className="hover:text-brand-text transition-colors cursor-pointer"
          >
            Decks
          </Link>
          <Link
            href="#faq"
            onClick={(e) => handleAnchorClick(e, "#faq")}
            className="hover:text-brand-text transition-colors cursor-pointer"
          >
            FAQ
          </Link>
          <Link
            href="#beta"
            onClick={(e) => handleAnchorClick(e, "#beta")}
            className="hover:text-brand-text transition-colors cursor-pointer"
          >
            Beta Club
          </Link>
        </div>

        {/* Right: Theme toggle + Download on Play Store button */}
        <div className="flex items-center gap-2 sm:gap-3 shrink-0">
          <ThemeToggle />

          <Link
            href={PLAY_STORE_WEB_URL}
            target="_blank"
            rel="noopener noreferrer"
            aria-label="Download Bujho on Google Play Store"
            className="btn-theme-primary inline-flex items-center gap-1.5 sm:gap-2 font-lilita text-xs sm:text-sm uppercase tracking-wider px-3 py-2 sm:px-4 sm:py-2 rounded-full shadow-sm hover:scale-105 active:scale-95 transition-all text-center select-none cursor-pointer min-h-9.5"
          >
            <Image
              src="/images/google-play.webp"
              alt="Google Play"
              width={18}
              height={18}
              className="w-4 h-4 shrink-0 drop-shadow-[0_2px_4px_rgba(0,0,0,0.35)]"
            />
            <span className="sm:hidden">Get App</span>
            <span className="hidden sm:inline">Get on Play Store</span>
          </Link>
        </div>
      </nav>
    </header>
  );
}

export default Navbar;
