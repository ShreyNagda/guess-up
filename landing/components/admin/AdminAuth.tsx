"use client";

import React, { useState } from "react";
import { signInWithEmailAndPassword } from "firebase/auth";
import { getFirebaseAuth } from "../../lib/firebase";

interface AdminAuthProps {
  onAuthenticated?: () => void;
}

export function AdminAuth({ onAuthenticated }: AdminAuthProps) {
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [error, setError] = useState("");
  const [loading, setLoading] = useState(false);

  const handleLogin = async (e: React.FormEvent<HTMLFormElement>) => {
    e.preventDefault();
    setError("");
    setLoading(true);

    try {
      const auth = getFirebaseAuth();
      await signInWithEmailAndPassword(auth, email.trim(), password);
      if (onAuthenticated) {
        onAuthenticated();
      }
    } catch (err: any) {
      console.error("Firebase auth error:", err);

      let msg = "Invalid admin credentials.";
      const code = err?.code;
      if (
        code === "auth/invalid-credential" ||
        code === "auth/wrong-password"
      ) {
        msg = "Incorrect email or password. Verify credentials in Firebase Console.";
      } else if (code === "auth/user-not-found") {
        msg = "No user found with this email in Firebase Console (Authentication > Users).";
      } else if (code === "auth/invalid-email") {
        msg = "Please enter a valid email address.";
      } else if (code === "auth/user-disabled") {
        msg = "This admin user account has been disabled in Firebase Console.";
      } else if (code === "auth/operation-not-allowed") {
        msg = "Email/Password sign-in provider is disabled in Firebase Console. Please enable it under Authentication > Sign-in method.";
      } else if (code === "auth/too-many-requests") {
        msg = "Too many failed attempts. Please wait a moment before trying again.";
      } else if (err?.message) {
        msg = err.message;
      }
      setError(msg);
    } finally {
      setLoading(false);
    }
  };

  return (
    <div
      style={{
        fontFamily:
          'Inter, system-ui, -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif',
      }}
      className="min-h-screen bg-slate-50 text-zinc-900 flex items-center justify-center p-4 selection:bg-party-orange selection:text-white"
    >
      <div className="w-full max-w-sm bg-white border border-zinc-200 rounded-lg p-6 shadow-xs">
        <h1 className="text-xl font-bold text-zinc-900 mb-6 tracking-tight">
          Admin Login
        </h1>

        {error && (
          <div className="mb-4 p-2.5 rounded-md bg-red-50 border border-red-200 text-red-700 text-xs leading-relaxed">
            {error}
          </div>
        )}

        <form onSubmit={handleLogin} className="space-y-4">
          <div>
            <label
              htmlFor="admin-email-input"
              className="block text-xs font-semibold text-zinc-700 mb-1.5"
            >
              Email
            </label>
            <input
              id="admin-email-input"
              type="email"
              required
              autoComplete="email"
              value={email}
              onChange={(e) => setEmail(e.target.value)}
              placeholder="admin@bujho.app"
              className="w-full h-9 px-3 rounded-md bg-white border border-zinc-200 text-sm text-zinc-900 placeholder:text-zinc-400 focus:outline-hidden focus:border-party-orange focus:ring-1 focus:ring-party-orange"
            />
          </div>

          <div>
            <label
              htmlFor="admin-password-input"
              className="block text-xs font-semibold text-zinc-700 mb-1.5"
            >
              Password
            </label>
            <input
              id="admin-password-input"
              type="password"
              required
              autoComplete="current-password"
              value={password}
              onChange={(e) => setPassword(e.target.value)}
              placeholder="••••••••••••"
              className="w-full h-9 px-3 rounded-md bg-white border border-zinc-200 text-sm text-zinc-900 placeholder:text-zinc-400 focus:outline-hidden focus:border-party-orange focus:ring-1 focus:ring-party-orange"
            />
          </div>

          <button
            type="submit"
            disabled={loading}
            className="w-full h-9 bg-party-orange hover:bg-orange-600 text-white font-medium text-xs rounded-md transition-colors cursor-pointer shadow-xs disabled:opacity-50 mt-2"
          >
            {loading ? "Authenticating..." : "Sign In to Admin"}
          </button>
        </form>
      </div>
    </div>
  );
}
