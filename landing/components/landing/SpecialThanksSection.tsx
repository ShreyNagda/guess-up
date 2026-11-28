"use client";

import React from "react";
import { motion } from "framer-motion";
import { UserCheck } from "lucide-react";

interface FoundingTesterItem {
  name: string;
  role: string;
  badge: string;
  gradient: string;
}

const FOUNDING_TESTERS: FoundingTesterItem[] = [
  {
    name: "Atharva Patil",
    role: "Founding Tester #01",
    badge: "The Game Breaker",
    gradient: "from-party-pink to-party-orange",
  },
  {
    name: "Harsh Nagda",
    role: "Founding Tester #02",
    badge: "Lead Bug Hunter",
    gradient: "from-party-cyan to-brand-primary",
  },
  {
    name: "Siddharth Jain",
    role: "Founding Tester #03",
    badge: "Clue Master",
    gradient: "from-party-purple to-party-pink",
  },
  {
    name: "Shreshth Vora",
    role: "Founding Tester #04",
    badge: "Precision Tilter",
    gradient: "from-brand-primary to-party-orange",
  },
  {
    name: "Kunal Chaudari",
    role: "Founding Tester #05",
    badge: "Chaos Specialist",
    gradient: "from-emerald-400 to-party-cyan",
  },
];

export function SpecialThanksSection() {
  const getInitials = (name: string) => {
    const parts = name.trim().split(/\s+/);
    if (parts.length === 1) return parts[0].slice(0, 2).toUpperCase();
    return (parts[0][0] + parts[parts.length - 1][0]).toUpperCase();
  };

  return (
    <section
      id="special-thanks"
      aria-labelledby="special-thanks-title"
      className="py-10 sm:py-16 bg-transparent transition-colors duration-300 relative scroll-mt-16 overflow-hidden"
    >
      <div className="max-w-6xl mx-auto px-4 sm:px-6 relative z-10">
        {/* Section Header */}
        <header className="text-center max-w-2xl mx-auto mb-7 sm:mb-10">
          <div className="inline-flex items-center gap-2 px-3 py-1 rounded-full bg-party-pink/10 border border-party-pink/25 text-party-pink text-[11px] font-black uppercase tracking-wider mb-2.5">
            <span>Special Thanks</span>
          </div>
          <h2
            id="special-thanks-title"
            className="font-lilita text-3xl sm:text-4xl md:text-5xl text-brand-text uppercase tracking-tight mb-2"
          >
            Built With Friends.
          </h2>
          <p className="font-manrope text-xs sm:text-sm text-brand-muted font-bold">
            Big love to the founding crew who tested early builds so Bujho
            could graduate to Google Play.
          </p>
        </header>

        {/* Mobile-first Horizontal Snap Strip -> 5-col Grid on Desktop */}
        <div className="flex overflow-x-auto snap-x snap-mandatory gap-3 pb-3 -mx-4 px-4 sm:mx-0 sm:px-0 sm:grid sm:grid-cols-3 lg:grid-cols-5 sm:gap-4 items-stretch mb-6 scrollbar-none">
          {FOUNDING_TESTERS.map((tester, index) => (
            <motion.article
              key={tester.name}
              initial={{ opacity: 0, y: 10 }}
              whileInView={{ opacity: 1, y: 0 }}
              viewport={{ once: true }}
              transition={{ duration: 0.25, delay: index * 0.04 }}
              className="min-w-[62vw] sm:min-w-0 snap-center p-4 rounded-2xl bg-brand-surface border border-brand-border shadow-xs flex flex-col justify-between h-full"
            >
              <div>
                <div className="flex items-center justify-between mb-3">
                  <div
                    className={`w-10 h-10 rounded-xl bg-linear-to-br ${tester.gradient} p-0.5`}
                  >
                    <div className="w-full h-full rounded-[9px] bg-neutral-900 flex items-center justify-center font-lilita text-sm text-white font-black">
                      {getInitials(tester.name)}
                    </div>
                  </div>
                  <UserCheck className="w-3.5 h-3.5 text-emerald-500" />
                </div>

                <h3
                  className="font-lilita text-base sm:text-lg text-brand-text uppercase tracking-tight truncate"
                  title={tester.name}
                >
                  {tester.name}
                </h3>
                <p className="font-manrope text-[11px] font-bold text-brand-muted truncate">
                  {tester.role}
                </p>
              </div>

              <div className="mt-3 pt-2.5 border-t border-brand-border/60">
                <span className="text-[10px] font-manrope font-black text-brand-muted">
                  {tester.badge}
                </span>
              </div>
            </motion.article>
          ))}
        </div>

        {/* Solo Dev Authentic Note */}
        <div className="p-4 sm:p-6 rounded-2xl bg-brand-surface/80 border border-brand-border text-center sm:text-left flex flex-col sm:flex-row items-center gap-3.5 sm:gap-4">
          <div className="w-11 h-11 sm:w-12 sm:h-12 rounded-xl bg-brand-primary text-slate-900 font-lilita text-lg sm:text-xl font-black flex items-center justify-center shrink-0">
            SN
          </div>
          <div>
            <span className="font-lilita text-sm sm:text-base text-brand-text uppercase">
              A Quick Note from Shrey (Solo Dev)
            </span>
            <p className="font-manrope text-xs text-brand-muted font-bold leading-relaxed mt-0.5">
              &ldquo;These folks answered late-night texts, installed buggy debug
              builds on their phones, and yelled words across the table so I
              could tune tilt angles and timer counts. Every single one has a
              permanent spot in the Bujho in-game credits.&rdquo;
            </p>
          </div>
        </div>
      </div>
    </section>
  );
}

export default SpecialThanksSection;
