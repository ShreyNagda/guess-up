"use client";

import React, { useState } from "react";
import { ExternalLink } from "lucide-react";

interface SettingsManagerProps {
  userEmail?: string;
  onLogout: () => void;
}

export function SettingsManager({ userEmail, onLogout }: SettingsManagerProps) {
  const [clearedNotice, setClearedNotice] = useState(false);

  const handleClearCache = () => {
    try {
      localStorage.removeItem("bujho_admin_auth");
      localStorage.removeItem("guessup_admin_auth");
      localStorage.removeItem("bujho_admin_auth_expires_at");
      localStorage.removeItem("bujho_admin_session_hours");
      sessionStorage.clear();
      setClearedNotice(true);
      setTimeout(() => setClearedNotice(false), 3000);
    } catch (e) {
      console.error(e);
    }
  };

  const externalLinks = [
    {
      title: "Google Play Console",
      description: "Manage app releases, closed testing tracks, and store listing",
      url: "https://play.google.com/console",
    },
    {
      title: "Google Group (Beta Testers)",
      description: "Manage verified tester membership for bujho-testers@googlegroups.com",
      url: "https://groups.google.com/g/bujho-testers/members",
    },
    {
      title: "Firebase Console",
      description: "Cloud Firestore database, Authentication users, and cloud storage",
      url: "https://console.firebase.google.com/project/guess-up-646e0",
    },
    {
      title: "Production Landing Web",
      description: "Live web app and playtester registration page",
      url: "https://bujho.vercel.app",
    },
  ];

  return (
    <div className="space-y-6 max-w-4xl">
      {/* Page Header */}
      <div>
        <h1 className="text-xl font-semibold text-zinc-900">Settings</h1>
        <p className="text-xs text-zinc-500 mt-0.5">
          Account session, developer console links, and local cache management.
        </p>
      </div>

      {clearedNotice && (
        <div className="p-3 rounded-md bg-green-50 border border-green-200 text-green-800 text-xs">
          Local cache cleared successfully.
        </div>
      )}

      {/* Admin Session Card */}
      <div className="bg-white border border-zinc-200 rounded-lg p-5">
        <h2 className="text-sm font-semibold text-zinc-900 mb-4">
          Administrator Account
        </h2>
        <div className="divide-y divide-zinc-100 text-sm">
          <div className="py-2.5 flex items-center justify-between">
            <span className="text-zinc-500 text-xs">Signed In As</span>
            <span className="font-mono text-xs text-zinc-900">
              {userEmail || "admin@bujho.app"}
            </span>
          </div>
          <div className="py-2.5 flex items-center justify-between">
            <span className="text-zinc-500 text-xs">Status</span>
            <span className="text-emerald-500 text-xs font-medium">● Authenticated</span>
          </div>
          <div className="pt-3 flex justify-end">
            <button
              type="button"
              onClick={onLogout}
              className="h-8 px-3 rounded-md border border-rose-200 text-rose-500 hover:bg-rose-50 text-xs font-medium transition-colors cursor-pointer"
            >
              Sign Out
            </button>
          </div>
        </div>
      </div>

      {/* Consoles & External Links Card */}
      <div className="bg-white border border-zinc-200 rounded-lg p-5">
        <h2 className="text-sm font-semibold text-zinc-900 mb-1">
          Developer Consoles & External Links
        </h2>
        <p className="text-xs text-zinc-500 mb-4">
          Quick shortcuts to external services powering Bujho.
        </p>
        <div className="divide-y divide-zinc-100">
          {externalLinks.map((link) => (
            <div
              key={link.title}
              className="py-3 flex flex-col sm:flex-row sm:items-center justify-between gap-2"
            >
              <div>
                <div className="text-sm font-medium text-zinc-900">
                  {link.title}
                </div>
                <div className="text-xs text-zinc-500">{link.description}</div>
              </div>
              <a
                href={link.url}
                target="_blank"
                rel="noopener noreferrer"
                className="inline-flex items-center gap-1.5 text-xs font-medium text-orange-600 hover:text-orange-700 hover:underline shrink-0"
              >
                <span>Open console</span>
                <ExternalLink className="w-3.5 h-3.5" />
              </a>
            </div>
          ))}
        </div>
      </div>

      {/* Storage & Local Cache Card */}
      <div className="bg-white border border-zinc-200 rounded-lg p-5">
        <h2 className="text-sm font-semibold text-zinc-900 mb-4">
          Storage & Cache
        </h2>
        <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-3">
          <div>
            <div className="text-sm text-zinc-900">Browser Session Cache</div>
            <div className="text-xs text-zinc-500">
              Clear local cached authentication tokens and temporary app state.
            </div>
          </div>
          <button
            type="button"
            onClick={handleClearCache}
            className="h-8 px-3 rounded-md border border-zinc-200 text-zinc-700 hover:bg-zinc-100 text-xs font-medium transition-colors cursor-pointer shrink-0 self-start sm:self-auto"
          >
            Clear Cache
          </button>
        </div>
      </div>
    </div>
  );
}
