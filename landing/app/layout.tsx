import type { Metadata, Viewport } from "next";
import { Manrope, Lilita_One } from "next/font/google";
import "./globals.css";
import { ArcadeBackground } from "@/components/ui/ArcadeBackground";
import { ThemeProvider } from "@/components/providers/ThemeProvider";
import { SITE_URL, PLAY_STORE_WEB_URL } from "@/lib/config";

const manrope = Manrope({
  subsets: ["latin"],
  weight: ["400", "500", "700", "800"],
  variable: "--font-manrope",
  display: "swap",
});

const lilitaOne = Lilita_One({
  weight: "400",
  subsets: ["latin"],
  variable: "--font-lilita",
  display: "swap",
});

export const metadata: Metadata = {
  metadataBase: new URL(SITE_URL),
  title: {
    default: "Bujho – The Desi Charades & Offline Party Game for Android",
    template: "%s | Bujho",
  },
  description:
    "Download Bujho on Google Play. India's free, ad-free offline desi charades party game. Put the phone on your forehead, guess Bollywood, cricket, food & desi memes, and tilt to score.",
  applicationName: "Bujho",
  category: "games",
  classification: "Party Game, Word Game, Offline Multiplayer",
  verification: {
    google: "tauIxHUHEw88e7Ua7LJ2davVhf6bo8V3cy-BtEKa5jw",
  },
  keywords: [
    "Bujho",
    "Bujho game",
    "Bujho app",
    "download bujho",
    "bujho google play",
    "desi charades",
    "desi charades game",
    "desi charades app",
    "offline party game",
    "offline party game android",
    "headbands game india",
    "heads up hindi",
    "heads up indian version",
    "bollywood charades app",
    "cricket charades game",
    "indian party games",
    "charades with friends offline",
    "free offline party games no ads",
    "tilt charades game",
    "party games for hostel and house party",
  ],
  authors: [{ name: "Shrey Nagda" }],
  creator: "Shrey Nagda",
  publisher: "Bujho",
  formatDetection: {
    email: false,
    address: false,
    telephone: false,
  },
  icons: {
    icon: "/images/bujho-splash-icon.png",
    shortcut: "/images/bujho-splash-icon.png",
    apple: "/images/bujho-splash-icon.png",
  },
  alternates: {
    canonical: SITE_URL,
  },
  openGraph: {
    title: "Bujho – The Desi Charades & Offline Party Game",
    description:
      "Now live on Google Play! Phone on forehead. Friends screaming clues. Tilt to score. The ultimate 100% ad-free offline desi charades party game for Android.",
    url: SITE_URL,
    siteName: "Bujho",
    images: [
      {
        url: `${SITE_URL}/og-image.png`,
        width: 1200,
        height: 630,
        alt: "Bujho – The Desi Charades & Offline Party Game",
      },
    ],
    locale: "en_IN",
    type: "website",
  },
  twitter: {
    card: "summary_large_image",
    title: "Bujho – The Desi Charades & Offline Party Game",
    description:
      "Now live on Google Play! Phone on forehead. Friends screaming clues. Tilt to score. 100% free, offline, and zero ads.",
    images: [`${SITE_URL}/og-image.png`],
  },
  robots: {
    index: true,
    follow: true,
    googleBot: {
      index: true,
      follow: true,
      "max-video-preview": -1,
      "max-image-preview": "large",
      "max-snippet": -1,
    },
  },
};

export const viewport: Viewport = {
  width: "device-width",
  initialScale: 1,
  themeColor: [
    { media: "(prefers-color-scheme: light)", color: "#F4F6FC" },
    { media: "(prefers-color-scheme: dark)", color: "#0D0D12" },
  ],
};

// Rich Structured Data (JSON-LD) for Google Search & Answer Engines (AEO)
const jsonLdApp = {
  "@context": "https://schema.org",
  "@type": "MobileApplication",
  name: "Bujho",
  alternateName: [
    "Bujho - The Desi Charades Game",
    "Bujho Offline Party Game",
    "Bujho Desi Charades App",
  ],
  description:
    "Bujho is an offline, ad-free desi charades party game for Android. Place your phone on your forehead while friends act out clues from Bollywood, cricket, Indian street food, and desi memes, then tilt down to score or tilt up to pass.",
  applicationCategory: "GameApplication",
  operatingSystem: "Android 8.0 and above",
  softwareVersion: "2.1.0",
  inLanguage: ["en", "hi"],
  isAccessibleForFree: true,
  genre: ["Party Game", "Word Game", "Charades", "Offline Multiplayer Game"],
  offers: {
    "@type": "Offer",
    price: "0",
    priceCurrency: "INR",
    availability: "https://schema.org/InStock",
  },
  downloadUrl: PLAY_STORE_WEB_URL,
  installUrl: PLAY_STORE_WEB_URL,
  screenshot: [
    `${SITE_URL}/images/onboarding/dark/3.webp`,
    `${SITE_URL}/images/onboarding/dark/1.webp`,
    `${SITE_URL}/images/onboarding/dark/2.webp`,
    `${SITE_URL}/images/onboarding/dark/4.webp`,
    `${SITE_URL}/images/onboarding/dark/5.webp`,
  ],
  featureList: [
    "100% Offline Gameplay",
    "Zero Ads & No Paywalls",
    "No Signups Required",
    "Curated Desi Decks (Bollywood, Cricket, Street Food, Memes, Corporate Chaos)",
    "Tilt-to-Score & Tap Controls",
    "Solo & 2-Team Battle Mode",
    "Custom Deck Builder",
    "Shareable Round Scorecards",
  ],
  author: {
    "@type": "Person",
    name: "Shrey Nagda",
  },
};

const jsonLdWebSite = {
  "@context": "https://schema.org",
  "@type": "WebSite",
  name: "Bujho",
  alternateName: "Bujho - The Desi Charades & Offline Party Game",
  description:
    "Official website for Bujho, the free offline Indian charades party game for Android on Google Play.",
  url: SITE_URL,
  inLanguage: "en-IN",
};

const jsonLdHowTo = {
  "@context": "https://schema.org",
  "@type": "HowTo",
  name: "How to Play Bujho Desi Charades",
  description:
    "Play Bujho with friends at house parties, hostel rooms, or road trips in 5 simple steps without internet.",
  totalTime: "PT1M",
  step: [
    {
      "@type": "HowToStep",
      position: 1,
      name: "Choose Your Deck",
      text: "Select from built-in desi decks like Bollywood Buff, Cricket Fever, or Sweet & Spicy, or create your own custom deck. Choose Solo or 2-Team Battle mode.",
      image: `${SITE_URL}/images/onboarding/dark/3.webp`,
    },
    {
      "@type": "HowToStep",
      position: 2,
      name: "Place Phone on Forehead",
      text: "Hold your phone against your forehead with the screen facing your friends so they can see the hidden word.",
      image: `${SITE_URL}/images/onboarding/dark/1.webp`,
    },
    {
      "@type": "HowToStep",
      position: 3,
      name: "Friends Shout & Act Clues",
      text: "Your friends scream, mime, act, or dance out clues without saying the hidden word before the 60-second timer runs out.",
      image: `${SITE_URL}/images/onboarding/dark/2.webp`,
    },
    {
      "@type": "HowToStep",
      position: 4,
      name: "Tilt Down to Score, Up to Pass",
      text: "Tilt your phone down when you guess right for +1 point, or tilt up to pass. You can also switch to Tap Mode in settings.",
      image: `${SITE_URL}/images/onboarding/dark/4.webp`,
    },
    {
      "@type": "HowToStep",
      position: 5,
      name: "Score Streaks & Share Results",
      text: "Chain 3 or more correct answers for Hot Streaks, then view your accuracy breakdown and share your scorecard.",
      image: `${SITE_URL}/images/onboarding/dark/5.webp`,
    },
  ],
};

const jsonLdFaq = {
  "@context": "https://schema.org",
  "@type": "FAQPage",
  mainEntity: [
    {
      "@type": "Question",
      name: "Is Bujho really 100% free with no ads?",
      acceptedAnswer: {
        "@type": "Answer",
        text: "Yes, absolutely. Bujho has zero ads, zero popups, no subscriptions, and no paywalled decks.",
      },
    },
    {
      "@type": "Question",
      name: "Does Bujho work completely offline?",
      acceptedAnswer: {
        "@type": "Answer",
        text: "Yes. Once installed from Google Play, Bujho requires zero internet connection and works on flights, road trips, and house parties without Wi-Fi or mobile data.",
      },
    },
    {
      "@type": "Question",
      name: "Where can I download Bujho?",
      acceptedAnswer: {
        "@type": "Answer",
        text: `You can download Bujho directly from the official Google Play Store (${PLAY_STORE_WEB_URL}) on any Android smartphone running Android 8.0 or above.`,
      },
    },
    {
      "@type": "Question",
      name: "How do the tilt controls work?",
      acceptedAnswer: {
        "@type": "Answer",
        text: "Hold the phone vertically on your forehead facing your friends. Tilt down for +1 Correct or tilt up to Pass. You can also switch to Tap Mode in settings.",
      },
    },
    {
      "@type": "Question",
      name: "Can I create my own custom decks?",
      acceptedAnswer: {
        "@type": "Answer",
        text: "Yes. Bujho includes a built-in Custom Deck Builder so you can add inside jokes, college memories, or office slang and save as many custom decks as you like.",
      },
    },
    {
      "@type": "Question",
      name: "How does 2-Team Battle Mode work?",
      acceptedAnswer: {
        "@type": "Answer",
        text: "Select 2-Team Mode from the main menu, pick a round timer (30s, 60s, 90s, or 120s), and alternate between Team Red and Team Blue while the game tracks scores automatically.",
      },
    },
    {
      "@type": "Question",
      name: "Can I play Bujho on iPhone or iOS?",
      acceptedAnswer: {
        "@type": "Answer",
        text: "Bujho is currently available on Android via Google Play, with an iOS version planned on the roadmap.",
      },
    },
  ],
};

export default function RootLayout({
  children,
}: {
  children: React.ReactNode;
}) {
  return (
    <html
      lang="en"
      className={`${manrope.variable} ${lilitaOne.variable} scroll-smooth`}
      suppressHydrationWarning
    >
      <body className="min-h-screen bg-brand-bg text-brand-text transition-colors duration-300 font-sans selection:bg-brand-primary selection:text-brand-text relative">
        <ThemeProvider
          attribute="class"
          defaultTheme="dark"
          enableSystem={false}
        >
          <ArcadeBackground />
          {children}
        </ThemeProvider>
        {/* Structured Data for Google Search & Answer Engines */}
        <script
          type="application/ld+json"
          dangerouslySetInnerHTML={{ __html: JSON.stringify(jsonLdApp) }}
        />
        <script
          type="application/ld+json"
          dangerouslySetInnerHTML={{ __html: JSON.stringify(jsonLdWebSite) }}
        />
        <script
          type="application/ld+json"
          dangerouslySetInnerHTML={{ __html: JSON.stringify(jsonLdHowTo) }}
        />
        <script
          type="application/ld+json"
          dangerouslySetInnerHTML={{ __html: JSON.stringify(jsonLdFaq) }}
        />
      </body>
    </html>
  );
}
