"use client";

import React from "react";
import { motion } from "framer-motion";

interface RealDeck {
  name: string;
  icon: string;
  tag: string;
  description: string;
  sampleWords: string[];
  gradient: string;
  borderAccent: string;
}

const REAL_DECKS: RealDeck[] = [
  {
    name: "Bollywood Buff",
    icon: "🎬",
    tag: "Fan Favorite",
    description: "From Sholay dialogues to modern masala blockbusters.",
    sampleWords: [
      "Brahmastra",
      "Sholay",
      "DDLJ",
      "3 Idiots",
      "Pathaan",
      "Lagaan",
    ],
    gradient: "from-pink-500/15 via-rose-500/5 to-transparent",
    borderAccent: "border-pink-500/30 hover:border-pink-500/60",
  },
  {
    name: "Cricket Fever",
    icon: "🏏",
    tag: "Match Day",
    description: "Match-winning sixes, IPL rivalries, and legends.",
    sampleWords: [
      "MS Dhoni",
      "Virat Kohli",
      "Helicopter Shot",
      "Sachin",
      "Super Over",
      "Mankad",
    ],
    gradient: "from-amber-500/15 via-orange-500/5 to-transparent",
    borderAccent: "border-amber-500/30 hover:border-amber-500/60",
  },
  {
    name: "Sweet & Spicy",
    icon: "🌶️",
    tag: "Street Food",
    description: "Desi midnight cravings, chaat stalls, and sweets.",
    sampleWords: [
      "Vada Pav",
      "Gol Gappa",
      "Biryani",
      "Jalebi",
      "Butter Chicken",
      "Masala Dosa",
    ],
    gradient: "from-emerald-500/15 via-teal-500/5 to-transparent",
    borderAccent: "border-emerald-500/30 hover:border-emerald-500/60",
  },
  {
    name: "Corporate Chaos",
    icon: "💼",
    tag: "Work Life",
    description: "Daily standup panic, salary slips, and office gossip.",
    sampleWords: [
      "Scrum Call",
      "Work from Home",
      "Manager",
      "Sick Leave",
      "Salary Slip",
      "Appraisal",
    ],
    gradient: "from-blue-500/15 via-indigo-500/5 to-transparent",
    borderAccent: "border-blue-500/30 hover:border-blue-500/60",
  },
  {
    name: "Incredible India",
    icon: "🇮🇳",
    tag: "Culture & Life",
    description: "Iconic monuments, auto rickshaws, and traditions.",
    sampleWords: [
      "Mumbai Local",
      "Auto Rickshaw",
      "Taj Mahal",
      "Diwali",
      "Chai Tapri",
      "UPI Payment",
    ],
    gradient: "from-orange-500/15 via-red-500/5 to-transparent",
    borderAccent: "border-orange-500/30 hover:border-orange-500/60",
  },
  {
    name: "Meme Central",
    icon: "😎",
    tag: "Viral Banter",
    description: "Timeless desi templates, punchlines, and hostel humor.",
    sampleWords: [
      "Rasode Mein Kaun Tha",
      "Jal Lijiye",
      "Binod",
      "Control Uday",
      "Choti Bachi Ho Kya",
    ],
    gradient: "from-purple-500/15 via-violet-500/5 to-transparent",
    borderAccent: "border-purple-500/30 hover:border-purple-500/60",
  },
];

export function DecksSection() {
  return (
    <section
      id="decks"
      aria-labelledby="decks-title"
      className="py-12 sm:py-20 bg-transparent transition-colors duration-300 scroll-mt-16"
    >
      <div className="max-w-6xl mx-auto px-4 sm:px-6">
        {/* Section Header */}
        <header className="text-center max-w-2xl mx-auto mb-8 sm:mb-12">
          <div className="inline-flex items-center gap-2 px-3 py-1 rounded-full bg-party-cyan/10 border border-party-cyan/25 text-party-cyan text-[11px] sm:text-xs font-black uppercase tracking-wider mb-2.5">
            <span>Built-In Decks &amp; Content</span>
          </div>
          <h2
            id="decks-title"
            className="font-lilita text-3xl sm:text-5xl md:text-6xl text-brand-text uppercase tracking-tight mb-2.5"
          >
            Real Desi Decks. Zero Filler.
          </h2>
          <p className="font-manrope text-xs sm:text-base text-brand-muted font-bold">
            Curated for Indian pop culture, cricket, Bollywood, and food lovers.
            Every word tested for party energy.
          </p>
        </header>

        {/* Mobile-First Swipe Hint */}
        <p className="sm:hidden text-[11px] font-manrope font-extrabold text-brand-muted uppercase tracking-wider text-center mb-3">
          ← Swipe to explore all 6 decks →
        </p>

        {/* Mobile-First Horizontal Snap Carousel -> Responsive Grid on Tablet/Desktop */}
        <div className="flex overflow-x-auto snap-x snap-mandatory gap-3.5 pb-4 -mx-4 px-4 sm:mx-0 sm:px-0 sm:grid sm:grid-cols-2 lg:grid-cols-3 sm:gap-5 items-stretch scrollbar-none">
          {REAL_DECKS.map((deck, idx) => (
            <motion.article
              key={deck.name}
              initial={{ opacity: 0, y: 12 }}
              whileInView={{ opacity: 1, y: 0 }}
              viewport={{ once: true }}
              transition={{ duration: 0.3, delay: idx * 0.04 }}
              className={`min-w-[82vw] sm:min-w-0 snap-center self-stretch min-h-[280px] sm:min-h-[300px] p-5 sm:p-6 rounded-3xl bg-brand-surface border ${deck.borderAccent} shadow-sm hover:shadow-lg transition-all flex flex-col justify-between h-full relative overflow-hidden select-none`}
            >
              <div
                className={`absolute inset-0 bg-linear-to-br ${deck.gradient} pointer-events-none`}
              />

              <div className="relative z-10 flex flex-col flex-1 justify-between h-full">
                <div>
                  <div className="flex items-center justify-between mb-3.5">
                    <span className="text-2xl sm:text-3xl p-2 rounded-2xl bg-brand-card border border-brand-border/60 shadow-xs">
                      {deck.icon}
                    </span>
                    <span className="px-2.5 py-1 rounded-full bg-brand-card/90 border border-brand-border text-[10px] sm:text-[11px] font-manrope font-black text-brand-text uppercase tracking-wider">
                      {deck.tag}
                    </span>
                  </div>

                  <h3 className="font-lilita text-xl sm:text-2xl text-brand-text uppercase tracking-tight mb-1.5">
                    {deck.name}
                  </h3>
                  <p className="font-manrope text-xs sm:text-sm text-brand-muted font-bold mb-4 leading-relaxed">
                    {deck.description}
                  </p>
                </div>

                {/* Sample Word Pills - Pinned to bottom */}
                <div className="flex flex-wrap gap-1.5 pt-3 mt-auto border-t border-brand-border/40">
                  {deck.sampleWords.map((word) => (
                    <span
                      key={word}
                      className="px-2.5 py-1 rounded-lg bg-brand-card border border-brand-border/70 text-brand-text text-[11px] sm:text-xs font-manrope font-extrabold"
                    >
                      {word}
                    </span>
                  ))}
                </div>
              </div>
            </motion.article>
          ))}
        </div>
      </div>
    </section>
  );
}

export default DecksSection;
