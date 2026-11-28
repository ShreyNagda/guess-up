"use client";

import React from "react";
import { motion } from "framer-motion";

export function VibeChipStrip() {
  const chips = [
    "🚫 No ads",
    "✈️ Works offline",
    "👆 Tilt controls",
    "⚔️ 2-team mode",
    "🎨 Custom decks",
    "⚡ No signup",
  ];

  const marqueeItems = [...chips, ...chips, ...chips, ...chips];

  return (
    <aside
      aria-label="Bujho Key Highlights Marquee"
      className="py-5 sm:py-8 bg-transparent border-y border-brand-border/40 overflow-hidden transition-colors duration-300"
    >
      <div className="w-full flex overflow-hidden select-none">
        <motion.div
          className="flex items-center gap-3 sm:gap-6 shrink-0"
          animate={{ x: ["0%", "-50%"] }}
          transition={{
            repeat: Infinity,
            repeatType: "loop",
            duration: 30,
            ease: "linear",
          }}
        >
          {marqueeItems.map((chip, idx) => (
            <div
              key={idx}
              className="font-manrope text-xs sm:text-sm md:text-base font-black whitespace-nowrap px-4 sm:px-6 py-2 sm:py-3 rounded-full bg-brand-surface/90 backdrop-blur-md text-brand-text border border-brand-border shadow-xs shrink-0 select-none"
            >
              {chip}
            </div>
          ))}
        </motion.div>
      </div>
    </aside>
  );
}

export default VibeChipStrip;
