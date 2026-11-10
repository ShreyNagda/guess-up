"use client";

export const dynamic = "force-dynamic";

import React, { useState, useEffect } from "react";
import { onAuthStateChanged, signOut } from "firebase/auth";
import { Menu, X, Layers, Settings } from "lucide-react";
import { getFirebaseAuth } from "@/lib/firebase";
import { AdminAuth } from "@/components/admin/AdminAuth";
import { DecksManager } from "@/components/admin/DecksManager";
import { SettingsManager } from "@/components/admin/SettingsManager";

// Internal session duration: 24 hours
const INTERNAL_SESSION_DURATION_MS = 24 * 60 * 60 * 1000;

export default function AdminPage() {
  const [isAuthenticated, setIsAuthenticated] = useState<boolean>(false);
  const [userEmail, setUserEmail] = useState<string>("");
  const [activeModule, setActiveModule] = useState<"decks" | "settings">("decks");
  const [isMobileMenuOpen, setIsMobileMenuOpen] = useState<boolean>(false);
  const [mounted, setMounted] = useState<boolean>(false);

  const handleLogout = async () => {
    try {
      const auth = getFirebaseAuth();
      await signOut(auth);
    } catch (e) {
      console.error(e);
    }
    try {
      localStorage.removeItem("bujho_admin_auth");
      localStorage.removeItem("guessup_admin_auth");
      localStorage.removeItem("bujho_admin_auth_expires_at");
      localStorage.removeItem("bujho_admin_session_hours");
    } catch (e) {}
    setIsAuthenticated(false);
    setUserEmail("");
  };

  // Auth state listener on mount
  useEffect(() => {
    try {
      const auth = getFirebaseAuth();
      const unsubscribe = onAuthStateChanged(auth, async (user) => {
        if (user) {
          // Check if session has expired after 24h
          const expiresAtStr = localStorage.getItem("bujho_admin_auth_expires_at");
          const expiresAt = expiresAtStr ? parseInt(expiresAtStr, 10) : 0;

          if (expiresAt && Date.now() > expiresAt) {
            await handleLogout();
          } else {
            // Valid session! Ensure expiration timestamp is active for 24h
            if (!expiresAt) {
              const newExpires = Date.now() + INTERNAL_SESSION_DURATION_MS;
              try {
                localStorage.setItem("bujho_admin_auth_expires_at", String(newExpires));
                localStorage.setItem("bujho_admin_auth", "true");
              } catch (e) {}
            }
            setIsAuthenticated(true);
            setUserEmail(user.email || "");
          }
        } else {
          // Fallback check if user authenticated via localStorage flag
          try {
            const authStatus =
              localStorage.getItem("bujho_admin_auth") ||
              localStorage.getItem("guessup_admin_auth");
            const expiresAtStr = localStorage.getItem("bujho_admin_auth_expires_at");
            const expiresAt = expiresAtStr ? parseInt(expiresAtStr, 10) : 0;

            if (authStatus === "true" && (!expiresAt || Date.now() <= expiresAt)) {
              setIsAuthenticated(true);
            } else {
              setIsAuthenticated(false);
            }
          } catch (e) {
            setIsAuthenticated(false);
          }
        }
        setMounted(true);
      });

      return () => unsubscribe();
    } catch (e) {
      console.error(e);
      setMounted(true);
    }
  }, []);

  // Periodic session expiration verification (every 30s in the background)
  useEffect(() => {
    if (!isAuthenticated) return;

    const verifySession = async () => {
      const expiresAtStr = localStorage.getItem("bujho_admin_auth_expires_at");
      if (expiresAtStr) {
        const expiresAt = parseInt(expiresAtStr, 10);
        if (expiresAt && Date.now() > expiresAt) {
          await handleLogout();
        }
      }
    };

    const interval = setInterval(verifySession, 30000);
    window.addEventListener("focus", verifySession);

    return () => {
      clearInterval(interval);
      window.removeEventListener("focus", verifySession);
    };
  }, [isAuthenticated]);

  if (!mounted || !isAuthenticated) {
    return <AdminAuth onAuthenticated={() => setIsAuthenticated(true)} />;
  }

  const moduleTitle = activeModule === "decks" ? "Decks" : "Settings";

  return (
    <div className="flex min-h-screen bg-slate-50 text-zinc-900">
      {/* Mobile Drawer Backdrop */}
      {isMobileMenuOpen && (
        <div
          onClick={() => setIsMobileMenuOpen(false)}
          className="fixed inset-0 z-40 bg-black/30 md:hidden"
        />
      )}

      {/* Desktop & Mobile Sidebar Navigation */}
      <aside
        className={`fixed md:static inset-y-0 left-0 z-50 w-64 bg-white border-r border-zinc-200 p-5 flex flex-col justify-between transform transition-transform duration-200 ease-in-out md:translate-x-0 ${
          isMobileMenuOpen ? "translate-x-0 shadow-xl" : "-translate-x-full md:shadow-none"
        }`}
      >
        <div>
          {/* Header & Mobile Close */}
          <div className="flex items-center justify-between mb-6 px-1">
            <span className="text-xs font-bold text-zinc-500 uppercase tracking-wider">
              Bujho Admin
            </span>
            <button
              type="button"
              onClick={() => setIsMobileMenuOpen(false)}
              className="p-1 rounded text-zinc-500 hover:text-zinc-900 md:hidden cursor-pointer"
            >
              <X className="w-5 h-5" />
            </button>
          </div>

          <nav className="space-y-1">
            <button
              type="button"
              onClick={() => {
                setActiveModule("decks");
                setIsMobileMenuOpen(false);
              }}
              className={`w-full flex items-center gap-2.5 px-3 py-2 rounded-md text-sm transition-colors cursor-pointer ${
                activeModule === "decks"
                  ? "bg-orange-50 text-orange-600 font-semibold border-l-2 border-orange-600"
                  : "text-zinc-500 hover:bg-zinc-100 hover:text-zinc-900 font-medium"
              }`}
            >
              <Layers className="w-4 h-4 shrink-0" />
              <span>Decks</span>
            </button>

            <button
              type="button"
              onClick={() => {
                setActiveModule("settings");
                setIsMobileMenuOpen(false);
              }}
              className={`w-full flex items-center gap-2.5 px-3 py-2 rounded-md text-sm transition-colors cursor-pointer ${
                activeModule === "settings"
                  ? "bg-orange-50 text-orange-600 font-semibold border-l-2 border-orange-600"
                  : "text-zinc-500 hover:bg-zinc-100 hover:text-zinc-900 font-medium"
              }`}
            >
              <Settings className="w-4 h-4 shrink-0" />
              <span>Settings</span>
            </button>
          </nav>
        </div>

        {/* Sidebar Footer / User Info */}
        <div className="pt-4 border-t border-zinc-100 text-xs text-zinc-500">
          <div className="truncate font-mono">{userEmail || "admin@bujho.app"}</div>
          <div className="text-[11px] text-emerald-500 font-medium mt-0.5">● Connected</div>
        </div>
      </aside>

      {/* Main Content Area */}
      <div className="flex-1 flex flex-col min-w-0">
        {/* Simple Responsive Top Bar */}
        <header className="h-14 bg-white border-b border-zinc-200 px-4 sm:px-6 md:px-8 flex items-center justify-between sticky top-0 z-30">
          <div className="flex items-center gap-3">
            <button
              type="button"
              onClick={() => setIsMobileMenuOpen(true)}
              className="p-1.5 -ml-1.5 rounded-md text-zinc-500 hover:text-zinc-900 hover:bg-zinc-100 md:hidden cursor-pointer"
              title="Open menu"
            >
              <Menu className="w-5 h-5" />
            </button>
            <div className="text-base font-semibold text-zinc-900">
              {moduleTitle}
            </div>
          </div>

          <div className="flex items-center gap-3">
            {userEmail && (
              <span className="text-xs text-zinc-500 hidden sm:inline font-mono">
                {userEmail}
              </span>
            )}
            <button
              type="button"
              onClick={handleLogout}
              className="text-xs text-zinc-500 hover:text-rose-500 px-2.5 py-1 rounded border border-zinc-200 hover:border-rose-200 transition-colors cursor-pointer"
            >
              Sign out
            </button>
          </div>
        </header>

        {/* Content Body */}
        <main className="flex-1 p-4 sm:p-6 md:p-8 overflow-y-auto">
          {activeModule === "decks" && <DecksManager />}
          {activeModule === "settings" && (
            <SettingsManager userEmail={userEmail} onLogout={handleLogout} />
          )}
        </main>
      </div>
    </div>
  );
}
