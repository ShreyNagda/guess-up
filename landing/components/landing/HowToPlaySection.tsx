"use client";

import React, { useEffect, useState, useRef } from "react";
import Image from "next/image";
import { motion, AnimatePresence } from "framer-motion";
import { useTheme } from "next-themes";
import {
  Gamepad2,
  Smartphone,
  Users,
  RotateCcw,
  Trophy,
  ChevronLeft,
  ChevronRight,
  Sun,
  Moon,
  Maximize2,
  X,
} from "lucide-react";

interface StepData {
  step: number;
  imageFile: string;
  badge: string;
  title: string;
  description: string;
  highlight: string;
  icon: React.ReactNode;
}

const STEPS: StepData[] = [
  {
    step: 1,
    imageFile: "3.webp",
    badge: "01 • Pick Decks",
    title: "Choose Your Deck",
    description:
      "Select from Bollywood, Cricket, Food & Street Snacks, or create custom decks. Play Solo or 2-Team Battles.",
    highlight: "8 Starter Decks + Custom Builder",
    icon: <Gamepad2 className="w-4 h-4" />,
  },
  {
    step: 2,
    imageFile: "1.webp",
    badge: "02 • Placement",
    title: "Phone on Forehead",
    description:
      "Place your phone on your forehead with the screen facing friends. High contrast text is readable across the room.",
    highlight: "Shows word to friends, not you",
    icon: <Smartphone className="w-4 h-4" />,
  },
  {
    step: 3,
    imageFile: "2.webp",
    badge: "03 • Act Clues",
    title: "Friends Shout & Act",
    description:
      "Your friends scream, mime, act, or dance without saying the secret word before the 60-second timer runs out.",
    highlight: "Pure unfiltered party chaos",
    icon: <Users className="w-4 h-4" />,
  },
  {
    step: 4,
    imageFile: "4.webp",
    badge: "04 • Motion",
    title: "Tilt Down or Up",
    description:
      "Tilt down for Correct (+1 green flash) or tilt up to Pass (red flash). Or switch to Tap Mode anytime in settings.",
    highlight: "Tilt down: Correct • Tilt up: Pass",
    icon: <RotateCcw className="w-4 h-4" />,
  },
  {
    step: 5,
    imageFile: "5.webp",
    badge: "05 • Victory",
    title: "Score Streaks & Brag",
    description:
      "Chain 3+ correct answers for Hot Streaks! Review your round accuracy breakdown and share the scorecard.",
    highlight: "Accuracy stats & scorecard sharing",
    icon: <Trophy className="w-4 h-4" />,
  },
];

export function HowToPlaySection() {
  const { theme, resolvedTheme } = useTheme();
  const [mounted, setMounted] = useState(false);
  const [activeIndex, setActiveIndex] = useState(0);
  const [previewMode, setPreviewMode] = useState<"dark" | "light">("dark");
  const [isFullscreen, setIsFullscreen] = useState(false);
  const touchStartX = useRef<number | null>(null);

  useEffect(() => {
    setMounted(true);
  }, []);

  // Sync preview mode with site theme when theme changes
  useEffect(() => {
    if (mounted) {
      const currentTheme = resolvedTheme || theme;
      setPreviewMode(currentTheme === "light" ? "light" : "dark");
    }
  }, [mounted, resolvedTheme, theme]);

  // Keyboard navigation & Escape to close fullscreen
  useEffect(() => {
    if (!isFullscreen) return;
    const handleKeyDown = (e: KeyboardEvent) => {
      if (e.key === "Escape") setIsFullscreen(false);
      if (e.key === "ArrowRight")
        setActiveIndex((prev) => (prev + 1) % STEPS.length);
      if (e.key === "ArrowLeft")
        setActiveIndex((prev) => (prev - 1 + STEPS.length) % STEPS.length);
    };
    window.addEventListener("keydown", handleKeyDown);
    return () => window.removeEventListener("keydown", handleKeyDown);
  }, [isFullscreen]);

  const current = STEPS[activeIndex];

  const handleNext = () => {
    setActiveIndex((prev) => (prev + 1) % STEPS.length);
  };

  const handlePrev = () => {
    setActiveIndex((prev) => (prev - 1 + STEPS.length) % STEPS.length);
  };

  const handleTouchStart = (e: React.TouchEvent) => {
    touchStartX.current = e.touches[0].clientX;
  };

  const handleTouchEnd = (e: React.TouchEvent) => {
    if (touchStartX.current === null) return;
    const diff = touchStartX.current - e.changedTouches[0].clientX;
    if (Math.abs(diff) > 40) {
      if (diff > 0) handleNext();
      else handlePrev();
    }
    touchStartX.current = null;
  };

  return (
    <section
      id="how-to-play"
      aria-labelledby="how-to-play-title"
      className="min-h-dvh flex flex-col justify-center py-10 sm:py-16 bg-transparent transition-colors duration-300 scroll-mt-14"
    >
      <div className="max-w-5xl w-full mx-auto px-4 sm:px-6">
        {/* Compact Header + Light/Dark Image Switcher */}
        <header className="flex flex-col sm:flex-row sm:items-end justify-between gap-4 mb-6 sm:mb-8 text-center sm:text-left">
          <div>
            <div className="inline-flex items-center gap-1.5 px-3 py-1 rounded-full bg-party-orange/10 border border-party-orange/25 text-party-orange text-[11px] font-black uppercase tracking-wider mb-2">
              <span>In-Game &amp; Play Store Showcase</span>
            </div>
            <h2
              id="how-to-play-title"
              className="font-lilita text-3xl sm:text-5xl text-brand-text uppercase tracking-tight leading-none"
            >
              How to Play Bujho
            </h2>
          </div>

          {/* Explicit Light / Dark Screenshots Toggle */}
          {/* <div
            role="group"
            aria-label="Preview screenshots in Light or Dark mode"
            className="inline-flex items-center self-center sm:self-auto p-1 rounded-full bg-brand-surface border border-brand-border shadow-xs"
          >
            <button
              type="button"
              onClick={() => setPreviewMode("dark")}
              className={`inline-flex items-center gap-1.5 px-3.5 py-1.5 rounded-full text-xs font-manrope font-extrabold transition-all cursor-pointer select-none ${
                previewMode === "dark"
                  ? "bg-neutral-900 text-white shadow-xs"
                  : "text-brand-muted hover:text-brand-text"
              }`}
            >
              <Moon className="w-3.5 h-3.5" />
              <span>Dark Mode</span>
            </button>
            <button
              type="button"
              onClick={() => setPreviewMode("light")}
              className={`inline-flex items-center gap-1.5 px-3.5 py-1.5 rounded-full text-xs font-manrope font-extrabold transition-all cursor-pointer select-none ${
                previewMode === "light"
                  ? "bg-brand-primary text-slate-900 shadow-xs"
                  : "text-brand-muted hover:text-brand-text"
              }`}
            >
              <Sun className="w-3.5 h-3.5" />
              <span>Light Mode</span>
            </button>
          </div> */}
        </header>

        {/* Full-Screen-Feel Interactive Stage (Equal Height across all steps) */}
        <div
          onTouchStart={handleTouchStart}
          onTouchEnd={handleTouchEnd}
          className="rounded-3xl bg-brand-surface border border-brand-border shadow-xl p-3.5 sm:p-6 md:p-8 flex flex-col justify-between"
        >
          <div className="grid grid-cols-1 md:grid-cols-12 gap-5 sm:gap-8 items-center">
            {/* Large Image Showcase */}
            <div className="md:col-span-6 flex justify-center">
              <div className="relative w-full max-w-85 sm:max-w-95 h-[52dvh] sm:h-[58vh] max-h-130 min-h-85 rounded-2xl overflow-hidden bg-brand-card border border-brand-border/70 shadow-md group">
                <AnimatePresence mode="wait">
                  <motion.div
                    key={`${current.step}-${previewMode}`}
                    initial={{ opacity: 0.4, scale: 0.98 }}
                    animate={{ opacity: 1, scale: 1 }}
                    exit={{ opacity: 0.4, scale: 0.98 }}
                    transition={{ duration: 0.2 }}
                    className="relative w-full h-full cursor-pointer"
                    onClick={() => setIsFullscreen(true)}
                  >
                    <Image
                      src={`/images/onboarding/${previewMode}/${current.imageFile}`}
                      alt={`${current.title} (${previewMode} mode)`}
                      fill
                      priority
                      sizes="(max-width: 768px) 90vw, 420px"
                      className="object-contain"
                    />
                  </motion.div>
                </AnimatePresence>

                {/* Fullscreen Expand Button */}
                {/* <button
                  type="button"
                  onClick={() => setIsFullscreen(true)}
                  aria-label="View screenshot fullscreen"
                  className="absolute top-3 right-3 p-2 rounded-full bg-black/60 hover:bg-black/80 text-white backdrop-blur-xs transition-all cursor-pointer shadow-sm"
                >
                  <Maximize2 className="w-4 h-4" />
                </button> */}

                {/* Mobile Overlay Left/Right Tap Arrows */}
                <button
                  type="button"
                  onClick={handlePrev}
                  aria-label="Previous step"
                  className="md:hidden absolute left-2 top-1/2 -translate-y-1/2 p-2 rounded-full bg-black/50 text-white backdrop-blur-xs cursor-pointer"
                >
                  <ChevronLeft className="w-5 h-5" />
                </button>
                <button
                  type="button"
                  onClick={handleNext}
                  aria-label="Next step"
                  className="md:hidden absolute right-2 top-1/2 -translate-y-1/2 p-2 rounded-full bg-black/50 text-white backdrop-blur-xs cursor-pointer"
                >
                  <ChevronRight className="w-5 h-5" />
                </button>
              </div>
            </div>

            {/* Step Details & Controls (Consistent Min-Height so card never jumps) */}
            <div className="md:col-span-6 flex flex-col justify-between text-left md:min-h-90">
              <div>
                <div className="inline-flex items-center gap-2 px-3 py-1 rounded-full bg-brand-primary text-slate-900 text-xs font-manrope font-black uppercase tracking-wider mb-3">
                  <span>{current.icon}</span>
                  <span>{current.badge}</span>
                </div>

                <h3 className="font-lilita text-2xl sm:text-4xl text-brand-text uppercase tracking-tight mb-2.5 leading-tight">
                  {current.title}
                </h3>

                <p className="font-manrope text-sm sm:text-base text-brand-muted font-bold leading-relaxed mb-4 min-h-18">
                  {current.description}
                </p>

                <div className="p-3 sm:p-3.5 rounded-xl bg-brand-card border border-brand-border text-xs sm:text-sm font-manrope font-extrabold text-emerald-500 flex items-center gap-2 mb-5">
                  <span className="w-2 h-2 rounded-full bg-emerald-500 shrink-0" />
                  <span>{current.highlight}</span>
                </div>
              </div>

              {/* Step Switcher Controls */}
              <div className="flex flex-col gap-3 pt-4 border-t border-brand-border/60">
                <div className="flex items-center justify-between">
                  {/* Step Pills */}
                  <div className="flex items-center gap-1.5">
                    {STEPS.map((s, idx) => (
                      <button
                        key={s.step}
                        type="button"
                        onClick={() => setActiveIndex(idx)}
                        aria-label={`Step ${s.step}: ${s.title}`}
                        className={`h-8 min-w-8 px-2.5 rounded-full font-lilita text-xs transition-all cursor-pointer ${
                          activeIndex === idx
                            ? "bg-brand-primary text-slate-900 shadow-xs"
                            : "bg-brand-card text-brand-muted hover:text-brand-text border border-brand-border"
                        }`}
                      >
                        {s.step}
                      </button>
                    ))}
                  </div>

                  {/* Desktop Prev / Next */}
                  <div className="flex items-center gap-2">
                    <button
                      type="button"
                      onClick={handlePrev}
                      aria-label="Previous step"
                      className="p-2.5 rounded-full bg-brand-card border border-brand-border text-brand-text hover:bg-brand-primary hover:text-slate-900 transition-colors cursor-pointer"
                    >
                      <ChevronLeft className="w-4 h-4 sm:w-5 sm:h-5" />
                    </button>
                    <button
                      type="button"
                      onClick={handleNext}
                      aria-label="Next step"
                      className="p-2.5 rounded-full bg-brand-card border border-brand-border text-brand-text hover:bg-brand-primary hover:text-slate-900 transition-colors cursor-pointer"
                    >
                      <ChevronRight className="w-4 h-4 sm:w-5 sm:h-5" />
                    </button>
                  </div>
                </div>
              </div>
            </div>
          </div>
        </div>
      </div>

      {/* True Fullscreen Lightbox Modal */}
      <AnimatePresence>
        {isFullscreen && (
          <motion.div
            initial={{ opacity: 0 }}
            animate={{ opacity: 1 }}
            exit={{ opacity: 0 }}
            className="fixed inset-0 z-100 bg-black/95 backdrop-blur-md flex flex-col justify-between p-4 sm:p-6"
            onTouchStart={handleTouchStart}
            onTouchEnd={handleTouchEnd}
          >
            {/* Top Bar */}
            <div className="flex items-center justify-between gap-3 max-w-5xl w-full mx-auto">
              <div className="inline-flex items-center p-1 rounded-full bg-neutral-900 border border-neutral-800">
                <button
                  type="button"
                  onClick={() => setPreviewMode("dark")}
                  className={`inline-flex items-center gap-1.5 px-3 py-1.5 rounded-full text-xs font-manrope font-extrabold cursor-pointer ${
                    previewMode === "dark"
                      ? "bg-white text-black"
                      : "text-neutral-400 hover:text-white"
                  }`}
                >
                  <Moon className="w-3.5 h-3.5" />
                  <span>Dark</span>
                </button>
                <button
                  type="button"
                  onClick={() => setPreviewMode("light")}
                  className={`inline-flex items-center gap-1.5 px-3 py-1.5 rounded-full text-xs font-manrope font-extrabold cursor-pointer ${
                    previewMode === "light"
                      ? "bg-brand-primary text-slate-900"
                      : "text-neutral-400 hover:text-white"
                  }`}
                >
                  <Sun className="w-3.5 h-3.5" />
                  <span>Light</span>
                </button>
              </div>

              <button
                type="button"
                onClick={() => setIsFullscreen(false)}
                aria-label="Close fullscreen preview"
                className="p-2.5 rounded-full bg-neutral-900 border border-neutral-700 text-white hover:bg-neutral-800 cursor-pointer"
              >
                <X className="w-5 h-5" />
              </button>
            </div>

            {/* Center Fullscreen Image */}
            <div className="relative flex-1 w-full max-w-3xl mx-auto my-3 flex items-center justify-center">
              <Image
                src={`/images/onboarding/${previewMode}/${current.imageFile}`}
                alt={`${current.title} fullscreen (${previewMode} mode)`}
                fill
                sizes="100vw"
                className="object-contain"
                priority
              />
            </div>

            {/* Bottom Controls & Caption */}
            <div className="max-w-xl w-full mx-auto flex items-center justify-between gap-4 text-white">
              <button
                type="button"
                onClick={handlePrev}
                aria-label="Previous screenshot"
                className="p-3 rounded-full bg-neutral-900 border border-neutral-700 hover:bg-neutral-800 cursor-pointer shrink-0"
              >
                <ChevronLeft className="w-5 h-5" />
              </button>

              <div className="text-center">
                <p className="font-lilita text-base sm:text-xl uppercase tracking-wide">
                  {current.step}. {current.title}
                </p>
                <p className="font-manrope text-xs text-neutral-400 font-bold">
                  {current.highlight}
                </p>
              </div>

              <button
                type="button"
                onClick={handleNext}
                aria-label="Next screenshot"
                className="p-3 rounded-full bg-neutral-900 border border-neutral-700 hover:bg-neutral-800 cursor-pointer shrink-0"
              >
                <ChevronRight className="w-5 h-5" />
              </button>
            </div>
          </motion.div>
        )}
      </AnimatePresence>
    </section>
  );
}

export default HowToPlaySection;
