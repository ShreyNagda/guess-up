"use client";

import React from "react";
import { GOOGLE_GROUP_URL, WHATSAPP_GROUP_URL } from "@/lib/config";
import { Users2, ArrowUpRight } from "lucide-react";

export function FoundingTestersSection() {
  return (
    <section
      id="beta"
      aria-labelledby="beta-community-title"
      className="py-8 sm:py-14 bg-transparent transition-colors duration-300 scroll-mt-16"
    >
      <div className="max-w-4xl mx-auto px-4 sm:px-6">
        <div className="p-5 sm:p-8 rounded-3xl bg-brand-surface border border-brand-border shadow-xs text-center sm:text-left flex flex-col sm:flex-row items-center justify-between gap-5 sm:gap-6">
          <div className="max-w-xl">
            <div className="inline-flex items-center gap-1.5 px-3 py-1 rounded-full bg-brand-primary/10 text-brand-text text-[11px] font-manrope font-black uppercase tracking-wider mb-2">
              <Users2 className="w-3.5 h-3.5 text-brand-primary" />
              <span>Beta Testers &amp; Deck Creators</span>
            </div>

            <h3
              id="beta-community-title"
              className="font-lilita text-xl sm:text-3xl text-brand-text uppercase tracking-tight mb-1.5"
            >
              Want to Test Upcoming Decks Early?
            </h3>

            <p className="font-manrope text-xs sm:text-sm text-brand-muted font-bold leading-relaxed">
              Bujho is live on Google Play, but we&apos;re constantly building
              new decks. Join our beta community to test experimental features
              and suggest words before public releases.
            </p>
          </div>

          <div className="flex flex-col sm:flex-row items-center gap-2.5 shrink-0 w-full sm:w-auto">
            <a
              href={GOOGLE_GROUP_URL}
              target="_blank"
              rel="noopener noreferrer"
              className="w-full sm:w-auto min-h-[44px] inline-flex items-center justify-center gap-1.5 px-5 py-2.5 rounded-full bg-brand-card border border-brand-border text-brand-text text-xs font-manrope font-extrabold hover:border-brand-primary/60 transition-colors"
            >
              <span>Google Group</span>
              <ArrowUpRight className="w-3.5 h-3.5" />
            </a>

            <a
              href={WHATSAPP_GROUP_URL}
              target="_blank"
              rel="noopener noreferrer"
              className="w-full sm:w-auto min-h-[44px] inline-flex items-center justify-center gap-1.5 px-5 py-2.5 rounded-full bg-brand-card border border-brand-border text-brand-text text-xs font-manrope font-extrabold hover:border-brand-primary/60 transition-colors"
            >
              <span>WhatsApp Circle</span>
              <ArrowUpRight className="w-3.5 h-3.5" />
            </a>
          </div>
        </div>
      </div>
    </section>
  );
}

export default FoundingTestersSection;
