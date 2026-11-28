"use client";

import React, { useEffect } from "react";
import { Navbar } from "@/components/landing/Navbar";
import { HeroSection } from "@/components/landing/HeroSection";
import { VibeChipStrip } from "@/components/landing/VibeChipStrip";
import { HowToPlaySection } from "@/components/landing/HowToPlaySection";
import { DecksSection } from "@/components/landing/DecksSection";
import { SpecialThanksSection } from "@/components/landing/SpecialThanksSection";
import { FoundingTestersSection } from "@/components/landing/FoundingTestersSection";
import { FaqSection } from "@/components/landing/FaqSection";
import { Footer } from "@/components/landing/Footer";

export default function LandingPage() {
  useEffect(() => {
    const handleSmoothAnchor = (e: MouseEvent) => {
      const target = e.target as HTMLElement | null;
      const anchor = target?.closest('a[href^="#"]') as HTMLAnchorElement | null;
      if (!anchor) return;

      const href = anchor.getAttribute("href");
      if (!href || href === "#") return;

      const el = document.getElementById(href.slice(1));
      if (el) {
        e.preventDefault();
        el.scrollIntoView({ behavior: "smooth", block: "start" });
        window.history.pushState(null, "", href);
      }
    };

    document.addEventListener("click", handleSmoothAnchor);
    return () => document.removeEventListener("click", handleSmoothAnchor);
  }, []);

  return (
    <main className="relative z-10 min-h-screen bg-transparent text-brand-text transition-colors duration-300">
      {/* SECTION 1 — NAV */}
      <Navbar />

      {/* SECTION 2 — HERO (Real Game Concept & Google Play CTA) */}
      <HeroSection />

      {/* SECTION 3 — VIBE MARQUEE STRIP */}
      <VibeChipStrip />

      {/* SECTION 4 — HOW TO PLAY (Full-Screen Light & Dark Showcase) */}
      <HowToPlaySection />

      {/* SECTION 5 — REAL DECKS & GAME MODES */}
      <DecksSection />

      {/* SECTION 6 — SPECIAL THANKS (Founding Testers Hall of Fame) */}
      <SpecialThanksSection />

      {/* SECTION 7 — SUBDUED BETA CLUB INVITE */}
      <FoundingTestersSection />

      {/* SECTION 8 — FAQ */}
      <FaqSection />

      {/* SECTION 9 — FOOTER */}
      <Footer />
    </main>
  );
}
