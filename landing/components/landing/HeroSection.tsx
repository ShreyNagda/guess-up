"use client";

import React, { useEffect, useState } from "react";
import Image from "next/image";
import { motion } from "framer-motion";
import { useTheme } from "next-themes";
import { PLAY_STORE_WEB_URL } from "@/lib/config";
import { Check } from "lucide-react";

export function HeroSection() {
  const { theme, resolvedTheme } = useTheme();
  const [mounted, setMounted] = useState(false);

  useEffect(() => {
    setMounted(true);
  }, []);

  const isDark = mounted ? (resolvedTheme || theme) === "dark" : true;
  const themeFolder = isDark ? "dark" : "light";

  const handleScrollToHowToPlay = (e: React.MouseEvent<HTMLAnchorElement>) => {
    e.preventDefault();
    const el = document.getElementById("how-to-play");
    if (el) {
      el.scrollIntoView({ behavior: "smooth" });
      window.history.pushState(null, "", "#how-to-play");
    }
  };

  return (
    <section
      aria-labelledby="hero-title"
      className="relative pt-6 pb-10 sm:pt-14 sm:pb-16 overflow-hidden bg-transparent transition-colors duration-300"
    >
      <div className="max-w-5xl mx-auto px-4 sm:px-6 text-center">
        <motion.div
          initial={{ opacity: 0, y: 12 }}
          animate={{ opacity: 1, y: 0 }}
          transition={{ duration: 0.4, ease: "easeOut" }}
          className="flex flex-col items-center"
        >
          {/* Status Badge */}
          <div className="inline-flex items-center gap-2 px-3 py-1 rounded-full bg-emerald-500/10 border border-emerald-500/20 text-emerald-500 text-[10px] sm:text-xs font-black uppercase tracking-wider mb-3.5 sm:mb-5 select-none">
            <span className="w-2 h-2 rounded-full bg-emerald-500 animate-pulse" />
            <span>Now Live on Google Play</span>
          </div>

          {/* Main H1 - Mobile First */}
          <h1
            id="hero-title"
            className="font-lilita text-[2.75rem] sm:text-6xl md:text-7xl lg:text-8xl text-brand-text uppercase leading-[0.94] tracking-tight mb-3.5 sm:mb-5 max-w-4xl mx-auto"
          >
            The Desi
            <br />
            Heads Up Game.
          </h1>

          {/* Authentic Description */}
          <p className="font-manrope text-sm sm:text-lg md:text-xl text-brand-muted font-bold max-w-xl mx-auto mb-6 sm:mb-8 leading-snug">
            Phone on forehead. Friends screaming clues. Tilt down for correct,
            tilt up to pass. Made for house parties, hostel rooms, and family
            chaos.
          </p>

          {/* Mobile-First Production CTAs */}
          <div className="flex flex-col sm:flex-row items-stretch justify-center gap-2.5 sm:gap-3.5 mb-5 sm:mb-7 w-full max-w-md sm:max-w-lg mx-auto">
            <a
              href={PLAY_STORE_WEB_URL}
              target="_blank"
              rel="noopener noreferrer"
              aria-label="Download on Google Play"
              className="btn-theme-primary w-full sm:flex-1 h-14 sm:h-16 inline-flex items-center justify-center gap-3 font-lilita text-base sm:text-lg uppercase tracking-wider px-5 sm:px-6 rounded-full shadow-xl hover:scale-105 active:scale-95 transition-all select-none whitespace-nowrap cursor-pointer"
            >
              <Image
                src="/images/google-play.webp"
                alt="Google Play"
                width={24}
                height={24}
                className="w-5 h-5 sm:w-6 sm:h-6 shrink-0 drop-shadow-[0_2px_4px_rgba(0,0,0,0.35)]"
              />
              <span>Google Play</span>
            </a>

            <a
              href="#how-to-play"
              onClick={handleScrollToHowToPlay}
              className="w-full sm:flex-1 h-12 sm:h-16 inline-flex items-center justify-center font-manrope font-extrabold text-xs sm:text-sm uppercase tracking-wider px-5 sm:px-6 rounded-full border border-brand-border bg-brand-surface text-brand-muted hover:text-brand-text hover:border-brand-primary/40 transition-all select-none whitespace-nowrap cursor-pointer"
            >
              How It Works ↓
            </a>
          </div>

          {/* Micro-copy value props */}
          <div className="flex flex-wrap items-center justify-center gap-x-3 gap-y-1 text-[11px] sm:text-sm font-manrope font-extrabold text-brand-muted mb-7 sm:mb-10 select-none">
            <span className="flex items-center gap-1">
              <Check className="text-emerald-500" /> 100% Free
            </span>
            <span className="text-brand-border">•</span>
            <span className="flex items-center gap-1">
              <Check className="text-emerald-500" /> Zero Ads
            </span>
            <span className="text-brand-border">•</span>
            <span className="flex items-center gap-1">
              <Check className="text-emerald-500" /> Offline
            </span>
            <span className="text-brand-border">•</span>
            <span className="flex items-center gap-1">
              <Check className="text-emerald-500" /> Android 8.0+
            </span>
          </div>

          {/* Compact 2-Up Side-by-Side Preview even on Mobile */}
          {/* <div className="w-full max-w-3xl mx-auto grid grid-cols-2 gap-2.5 sm:gap-5 items-stretch justify-center">
            <motion.div
              whileHover={{ y: -3 }}
              transition={{ duration: 0.2 }}
              className="rounded-2xl sm:rounded-3xl bg-brand-surface border border-brand-border p-2 sm:p-3.5 shadow-lg flex flex-col justify-between items-center h-full"
            >
              <div className="w-full flex-1 flex flex-col">
                <div className="relative w-full aspect-3/4 rounded-xl sm:rounded-2xl overflow-hidden bg-brand-card">
                  <Image
                    src={`/images/onboarding/${themeFolder}/1.webp`}
                    alt="Player holding phone on forehead with Brahmastra card visible in Bujho"
                    fill
                    priority
                    sizes="(max-width: 640px) 45vw, 360px"
                    className="object-cover"
                  />
                </div>
                <div className="mt-2 sm:mt-3 text-center flex-1 flex flex-col justify-end px-0.5">
                  <p className="font-lilita text-xs sm:text-base text-brand-text uppercase tracking-wide leading-tight">
                    1. On Forehead
                  </p>
                  <p className="font-manrope text-[10px] sm:text-xs text-brand-muted font-bold mt-0.5 leading-snug">
                    Friends see the word, you don&apos;t!
                  </p>
                </div>
              </div>
            </motion.div>

            <motion.div
              whileHover={{ y: -3 }}
              transition={{ duration: 0.2 }}
              className="rounded-2xl sm:rounded-3xl bg-brand-surface border border-brand-border p-2 sm:p-3.5 shadow-lg flex flex-col justify-between items-center h-full"
            >
              <div className="w-full flex-1 flex flex-col">
                <div className="relative w-full aspect-3/4 rounded-xl sm:rounded-2xl overflow-hidden bg-brand-card">
                  <Image
                    src={`/images/onboarding/${themeFolder}/2.webp`}
                    alt="Friends excitedly shouting and dancing out clues in Bujho"
                    fill
                    priority
                    sizes="(max-width: 640px) 45vw, 360px"
                    className="object-cover"
                  />
                </div>
                <div className="mt-2 sm:mt-3 text-center flex-1 flex flex-col justify-end px-0.5">
                  <p className="font-lilita text-xs sm:text-base text-brand-text uppercase tracking-wide leading-tight">
                    2. Shout &amp; Act
                  </p>
                  <p className="font-manrope text-[10px] sm:text-xs text-brand-muted font-bold mt-0.5 leading-snug">
                    Mime clues before time runs out.
                  </p>
                </div>
              </div>
            </motion.div>
          </div> */}
        </motion.div>
      </div>
    </section>
  );
}

export default HeroSection;
