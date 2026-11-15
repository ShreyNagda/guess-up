"use client";

export const dynamic = "force-dynamic";

import React, { useState, useEffect } from "react";
import { onAuthStateChanged, signOut, User } from "firebase/auth";
import { LogOut, Layers } from "lucide-react";
import { getFirebaseAuth } from "@/lib/firebase";
import { AdminAuth } from "@/components/admin/AdminAuth";
import { DecksManager } from "@/components/admin/DecksManager";

export default function AdminPage() {
  const [currentUser, setCurrentUser] = useState<User | null>(null);
  const [mounted, setMounted] = useState<boolean>(false);

  const handleLogout = async () => {
    try {
      const auth = getFirebaseAuth();
      await signOut(auth);
    } catch (e) {
      console.error("Firebase sign out error:", e);
    }
    setCurrentUser(null);
  };

  // Pure Firebase Authentication listener - Zero client-side localStorage bypass
  useEffect(() => {
    try {
      const auth = getFirebaseAuth();
      const unsubscribe = onAuthStateChanged(auth, (user) => {
        setCurrentUser(user);
        setMounted(true);
      });

      return () => unsubscribe();
    } catch (e) {
      console.error("Firebase Auth listener initialization error:", e);
      setMounted(true);
    }
  }, []);

  if (!mounted) {
    return (
      <div className="min-h-screen bg-slate-50 flex items-center justify-center">
        <div className="text-xs font-mono text-zinc-400">
          Verifying session...
        </div>
      </div>
    );
  }

  if (!currentUser) {
    return <AdminAuth onAuthenticated={() => {}} />;
  }

  return (
    <div className="min-h-screen bg-slate-50 text-zinc-900 flex flex-col">
      {/* Admin Top Navigation Bar */}
      <header className="bg-white border-b border-zinc-200 sticky top-0 z-30 shadow-2xs">
        <div className="px-4 sm:px-6 md:px-8 h-14 flex items-center justify-between">
          <div className="flex items-center gap-2.5">
            <div className="w-8 h-8 rounded-lg bg-orange-50 border border-orange-200 flex items-center justify-center text-orange-600">
              <Layers className="w-4 h-4" />
            </div>
            <div>
              <span className="text-sm font-bold text-zinc-900 tracking-tight">
                Bujho Admin
              </span>
              <span className="hidden sm:inline text-xs text-zinc-500 ml-2 font-medium">
                Deck Management
              </span>
            </div>
          </div>

          <div className="flex items-center gap-3">
            {currentUser.email && (
              <div className="flex items-center gap-1.5 text-xs text-zinc-600 font-mono">
                <span className="w-2 h-2 rounded-full bg-emerald-500 inline-block" />
                <span>{currentUser.email}</span>
              </div>
            )}
            <button
              type="button"
              onClick={handleLogout}
              className="inline-flex items-center gap-1 text-xs text-zinc-600 hover:text-rose-600 px-2.5 py-1 rounded border border-zinc-200 hover:border-rose-200 transition-colors cursor-pointer"
            >
              <LogOut className="w-3.5 h-3.5" />
              <span>Sign out</span>
            </button>
          </div>
        </div>
      </header>

      {/* Main Single-Deck Management Content */}
      <main className="flex-1 p-4 sm:p-6 md:p-8 overflow-y-auto">
        <DecksManager />
      </main>
    </div>
  );
}
