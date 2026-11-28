"use client";

import React, { useState } from "react";
import { motion, AnimatePresence } from "framer-motion";
import { ChevronDown, HelpCircle } from "lucide-react";

interface FaqItem {
  question: string;
  answer: string;
}

export function FaqSection() {
  const [openIndex, setOpenIndex] = useState<number | null>(null);

  const faqs: FaqItem[] = [
    {
      question: "Is Bujho really 100% free with no ads?",
      answer:
        "Yes, absolutely. No ads, no popups, no subscriptions, and no paywalled decks. It was built for pure party chaos, not ad clicks.",
    },
    {
      question: "Does Bujho work completely offline?",
      answer:
        "Yes! Once installed from Google Play, Bujho requires zero internet connection. Play on flights, road trips, basements, or remote house parties without Wi-Fi or mobile data.",
    },
    {
      question: "Where can I download Bujho?",
      answer:
        "Directly from the official Google Play Store on any Android smartphone running Android 8.0 or above.",
    },
    {
      question: "How do the tilt controls work?",
      answer:
        "Hold the phone vertically on your forehead with the screen facing your friends. When you guess right, tilt your head/phone down for +1 Correct (green flash). To pass, tilt your phone up (red flash). You can also switch to Tap Mode in settings if you prefer touching the screen.",
    },
    {
      question: "Can I create my own custom decks?",
      answer:
        "Yes! Bujho features a built-in Custom Deck Builder. Add friends' inside jokes, college memories, or office slang and save as many custom decks as you like.",
    },
    {
      question: "How does 2-Team Battle Mode work?",
      answer:
        "Select 2-Team Mode from the main menu, choose your round timer (30s, 60s, 90s, or 120s), and alternate between Team Red and Team Blue. The game tallies scores automatically and crowns the winning team.",
    },
    {
      question: "Can I play on iPhone / iOS?",
      answer:
        "Bujho is currently Android-only while we polish the indie experience. An iOS version is in the works — stay tuned!",
    },
  ];

  const toggleFaq = (index: number) => {
    setOpenIndex(openIndex === index ? null : index);
  };

  return (
    <section
      id="faq"
      aria-labelledby="faq-title"
      className="py-10 sm:py-16 bg-transparent transition-colors duration-300 scroll-mt-16"
    >
      <div className="max-w-4xl mx-auto px-4 sm:px-6">
        <header className="text-center max-w-2xl mx-auto mb-8 sm:mb-10">
          <div className="inline-flex items-center gap-2 px-3 py-1 rounded-full bg-brand-primary/10 text-brand-text text-[11px] font-bold uppercase tracking-wider mb-2.5 border border-brand-border">
            <HelpCircle className="w-3.5 h-3.5 text-brand-primary" />
            <span>Frequently Asked Questions</span>
          </div>
          <h2
            id="faq-title"
            className="text-3xl sm:text-4xl md:text-5xl font-lilita text-brand-text tracking-tight mb-2 uppercase"
          >
            Got Questions?
          </h2>
          <p className="text-xs sm:text-sm text-brand-muted font-bold">
            Everything you need to know about gameplay, offline mode, and custom
            decks.
          </p>
        </header>

        <div className="space-y-2.5 sm:space-y-3">
          {faqs.map((faq, idx) => {
            const isOpen = openIndex === idx;
            return (
              <div
                key={idx}
                className="rounded-2xl bg-brand-surface/90 border border-brand-border overflow-hidden transition-all shadow-xs"
              >
                <button
                  type="button"
                  onClick={() => toggleFaq(idx)}
                  aria-expanded={isOpen}
                  aria-controls={`faq-answer-${idx}`}
                  id={`faq-button-${idx}`}
                  className="w-full p-4 sm:p-5 text-left flex items-center justify-between gap-3 font-manrope font-extrabold text-brand-text text-xs sm:text-base hover:text-brand-primary transition-colors cursor-pointer select-none min-h-[48px]"
                >
                  <span>{faq.question}</span>
                  <ChevronDown
                    className={`w-4 h-4 shrink-0 transition-transform duration-200 text-brand-muted ${
                      isOpen ? "rotate-180 text-brand-primary" : ""
                    }`}
                  />
                </button>

                <AnimatePresence>
                  {isOpen && (
                    <motion.div
                      id={`faq-answer-${idx}`}
                      role="region"
                      aria-labelledby={`faq-button-${idx}`}
                      initial={{ height: 0, opacity: 0 }}
                      animate={{ height: "auto", opacity: 1 }}
                      exit={{ height: 0, opacity: 0 }}
                      transition={{ duration: 0.2 }}
                    >
                      <div className="px-4 sm:px-5 pb-4 sm:pb-5 text-xs sm:text-sm text-brand-muted font-medium leading-relaxed border-t border-brand-border/60 pt-3">
                        {faq.answer}
                      </div>
                    </motion.div>
                  )}
                </AnimatePresence>
              </div>
            );
          })}
        </div>
      </div>
    </section>
  );
}

export default FaqSection;
