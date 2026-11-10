"use client";

import React, { useState, useEffect } from "react";
import {
  Plus,
  RefreshCw,
  X,
  Search,
} from "lucide-react";
import {
  Deck,
  getDecksFromFirestore,
  createDeckInFirestore,
  updateDeckInFirestore,
  deleteDeckFromFirestore,
} from "../../lib/firestore";

const EMOJI_OPTIONS = [
  "🎬",
  "🏏",
  "🍔",
  "😎",
  "🎵",
  "🏆",
  "📺",
  "💃",
  "⚡",
  "🚀",
  "🎉",
  "🔥",
  "🧠",
  "🎯",
];

export function DecksManager() {
  const [decks, setDecks] = useState<Deck[]>([]);
  const [loading, setLoading] = useState(true);
  const [searchTerm, setSearchTerm] = useState("");
  const [isModalOpen, setIsModalOpen] = useState(false);
  const [editingDeck, setEditingDeck] = useState<Deck | null>(null);

  // Form states
  const [name, setName] = useState("");
  const [icon, setIcon] = useState("🎬");
  const [description, setDescription] = useState("");
  const [isAvailable, setIsAvailable] = useState(true);
  const [isTrending, setIsTrending] = useState(false);
  const [sortOrder, setSortOrder] = useState(0);
  const [wordsInput, setWordsInput] = useState("");
  const [saving, setSaving] = useState(false);

  const fetchDecks = async () => {
    setLoading(true);
    const data = await getDecksFromFirestore();
    const sorted = [...data].sort((a, b) => {
      const orderA = typeof a.sortOrder === "number" ? a.sortOrder : 0;
      const orderB = typeof b.sortOrder === "number" ? b.sortOrder : 0;
      if (orderA !== orderB) return orderA - orderB;
      return (a.name || "").localeCompare(b.name || "");
    });
    setDecks(sorted);
    setLoading(false);
  };

  useEffect(() => {
    fetchDecks();
  }, []);

  const openCreateModal = () => {
    setEditingDeck(null);
    setName("");
    setIcon("🎬");
    setDescription("");
    setIsAvailable(true);
    setIsTrending(false);
    setSortOrder(decks.length);
    setWordsInput("");
    setIsModalOpen(true);
  };

  const openEditModal = (deck: Deck) => {
    setEditingDeck(deck);
    const deckName = deck.name || deck.title || "";
    const deckWords =
      (deck.words && deck.words.length > 0 ? deck.words : deck.cards) || [];
    setName(deckName);
    setIcon(deck.icon || "🎬");
    setDescription(deck.description || deck.desc || "");
    setIsAvailable(deck.isAvailable !== false);
    setIsTrending(Boolean(deck.isTrending));
    setSortOrder(Number(deck.sortOrder || 0));
    setWordsInput(deckWords.join(", "));
    setIsModalOpen(true);
  };

  const handleSave = async (e: React.FormEvent<HTMLFormElement>) => {
    e.preventDefault();
    if (!name.trim()) return;

    setSaving(true);
    const wordsArray = wordsInput
      .split(/[\n,]+/)
      .map((c) => c.replace(/"/g, "").trim())
      .filter((c) => c.length > 0);

    const deckData: any = {
      name: name.trim(),
      description: description.trim(),
      icon: icon.trim() || "🎬",
      isAvailable,
      isTrending,
      sortOrder: Number(sortOrder) || 0,
      words: wordsArray,
      wordsCount: wordsArray.length,
    };

    if (editingDeck?.gradient) {
      deckData.gradient = editingDeck.gradient;
    }

    try {
      if (editingDeck && editingDeck.id) {
        await updateDeckInFirestore(editingDeck.id, deckData);
      } else {
        await createDeckInFirestore(deckData);
      }
      setIsModalOpen(false);
      fetchDecks();
    } catch (err: any) {
      console.error("Firestore save deck error:", err);
      alert("Failed to save deck to Firestore. Check security rules or console.");
    } finally {
      setSaving(false);
    }
  };

  const handleDelete = async (id: string, deckName: string) => {
    if (confirm(`Delete deck "${deckName}"?`)) {
      try {
        await deleteDeckFromFirestore(id);
        fetchDecks();
      } catch (err: any) {
        console.error("Firestore delete error:", err);
        alert("Failed to delete deck. Check security rules or console.");
      }
    }
  };

  const filteredDecks = decks.filter(
    (d) =>
      (d.name || d.title || "")
        .toLowerCase()
        .includes(searchTerm.toLowerCase()) ||
      (d.description || d.desc || "")
        .toLowerCase()
        .includes(searchTerm.toLowerCase()),
  );

  const parsedWordsCount = wordsInput
    .split(",")
    .map((c) => c.trim())
    .filter((c) => c.length > 0).length;

  return (
    <div className="space-y-4">
      {/* Page Header */}
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-3">
        <div>
          <h1 className="text-xl font-semibold text-zinc-900">Decks</h1>
          <p className="text-xs text-zinc-500 mt-0.5">
            Manage category decks and card pools in order of display.
          </p>
        </div>

        <div className="flex items-center gap-2">
          <button
            type="button"
            onClick={fetchDecks}
            disabled={loading}
            title="Refresh decks"
            className="h-9 w-9 border border-zinc-200 bg-white rounded-md flex items-center justify-center text-zinc-500 hover:text-zinc-900 hover:bg-zinc-100 transition-colors cursor-pointer disabled:opacity-50"
          >
            <RefreshCw className={`w-3.5 h-3.5 ${loading ? "animate-spin" : ""}`} />
          </button>

          <button
            type="button"
            onClick={openCreateModal}
            className="h-9 px-3.5 bg-party-orange hover:bg-orange-600 text-white text-sm font-medium rounded-md flex items-center gap-1.5 transition-colors cursor-pointer shadow-xs"
          >
            <Plus className="w-4 h-4" />
            <span>Add Deck</span>
          </button>
        </div>
      </div>

      {/* Search / Filter Bar */}
      <div className="max-w-xs relative w-full">
        <input
          type="text"
          placeholder="Filter decks..."
          value={searchTerm}
          onChange={(e) => setSearchTerm(e.target.value)}
          className="w-full h-9 pl-8 pr-3 rounded-md bg-white border border-zinc-200 text-sm text-zinc-900 placeholder:text-zinc-400 focus:outline-hidden focus:border-party-orange focus:ring-1 focus:ring-party-orange"
        />
        <Search className="w-3.5 h-3.5 text-zinc-400 absolute left-2.5 top-3 pointer-events-none" />
      </div>

      {/* 1. Mobile Screen View (Clicking opens the dialog directly - NO horizontal scroll) */}
      <div className="block md:hidden space-y-2.5">
        {loading ? (
          <div className="bg-white border border-zinc-200 rounded-lg p-6 text-center text-xs text-zinc-500">
            Loading decks...
          </div>
        ) : filteredDecks.length === 0 ? (
          <div className="bg-white border border-zinc-200 rounded-lg p-6 text-center text-xs text-zinc-500">
            No decks found. Tap &quot;Add Deck&quot; to create one.
          </div>
        ) : (
          filteredDecks.map((deck, idx) => {
            const wordsCount =
              deck.wordsCount ?? (deck.words || deck.cards || []).length;
            const isActive = deck.isAvailable !== false;

            return (
              <div
                key={deck.id || idx}
                onClick={() => openEditModal(deck)}
                className="border border-zinc-200 rounded-lg p-3.5 flex items-center justify-between active:bg-zinc-100 transition-colors cursor-pointer shadow-2xs"
              >
                <div className="flex items-center gap-3 min-w-0">
                  <span className="text-2xl shrink-0">{deck.icon || "🎬"}</span>
                  <div className="min-w-0">
                    <div className="font-semibold text-sm text-zinc-900 truncate">
                      {deck.name || deck.title}
                    </div>
                    <div className="flex flex-wrap items-center gap-2 mt-0.5 text-xs text-zinc-500">
                      <span className="font-mono font-medium text-zinc-900">
                        Order #{deck.sortOrder ?? idx}
                      </span>
                      <span>•</span>
                      <span>{wordsCount} words</span>
                      <span>•</span>
                      {isActive ? (
                        <span className="text-emerald-500 font-medium">● Active</span>
                      ) : (
                        <span className="text-zinc-500 font-medium">● Inactive</span>
                      )}
                      {deck.isTrending && (
                        <span className="text-amber-500 font-medium">● Trending</span>
                      )}
                    </div>
                  </div>
                </div>

                <div className="text-xs font-semibold text-orange-600 shrink-0 ml-2">
                  Edit →
                </div>
              </div>
            );
          })
        )}
      </div>

      {/* 2. Wide Screen / Desktop View (Full Dense Data Table) */}
      <div className="hidden md:block bg-white border border-zinc-200 rounded-lg overflow-hidden shadow-2xs">
        <table className="w-full border-collapse text-sm">
          <thead>
            <tr className="text-left border-b border-zinc-200 text-xs font-medium text-zinc-500 bg-zinc-50/70">
              <th className="px-4 py-2.5">Name</th>
              <th className="px-4 py-2.5">Words</th>
              <th className="px-4 py-2.5">Order</th>
              <th className="px-4 py-2.5">Status</th>
              <th className="px-4 py-2.5 text-right">Actions</th>
            </tr>
          </thead>
          <tbody>
            {loading ? (
              <tr>
                <td colSpan={5} className="px-4 py-8 text-center text-xs text-zinc-500">
                  Loading decks...
                </td>
              </tr>
            ) : filteredDecks.length === 0 ? (
              <tr>
                <td colSpan={5} className="px-4 py-8 text-center text-xs text-zinc-500">
                  No decks found.
                </td>
              </tr>
            ) : (
              filteredDecks.map((deck, idx) => {
                const wordsCount =
                  deck.wordsCount ?? (deck.words || deck.cards || []).length;
                const isActive = deck.isAvailable !== false;

                return (
                  <tr
                    key={deck.id || deck.name}
                    className="border-b border-zinc-100 hover:bg-zinc-50/80 transition-colors"
                  >
                    {/* Name Column */}
                    <td className="px-4 py-3 text-zinc-900">
                      <div className="flex items-center gap-2.5">
                        <span className="text-base shrink-0">{deck.icon || "🎬"}</span>
                        <div className="min-w-0">
                          <div className="font-medium text-sm text-zinc-900 truncate">
                            {deck.name || deck.title}
                          </div>
                          {(deck.description || deck.desc) && (
                            <div className="text-xs text-zinc-500 truncate max-w-md">
                              {deck.description || deck.desc}
                            </div>
                          )}
                        </div>
                      </div>
                    </td>

                    {/* Words Column */}
                    <td className="px-4 py-3 text-xs text-zinc-700 font-mono tabular-nums">
                      {wordsCount}
                    </td>

                    {/* Sort Order Column */}
                    <td className="px-4 py-3 text-xs text-zinc-500 font-mono tabular-nums font-medium">
                      {deck.sortOrder ?? idx}
                    </td>

                    {/* Status Column */}
                    <td className="px-4 py-3">
                      <div className="flex items-center gap-2">
                        {isActive ? (
                          <span className="text-emerald-500 text-xs font-medium">
                            ● Active
                          </span>
                        ) : (
                          <span className="text-zinc-500 text-xs font-medium">
                            ● Inactive
                          </span>
                        )}
                        {deck.isTrending && (
                          <span className="text-amber-500 text-xs font-medium">
                            ● Trending
                          </span>
                        )}
                      </div>
                    </td>

                    {/* Actions Column */}
                    <td className="px-4 py-3 text-right">
                      <div className="inline-flex items-center gap-3">
                        <button
                          type="button"
                          onClick={() => openEditModal(deck)}
                          className="text-orange-600 hover:underline text-xs font-medium cursor-pointer"
                        >
                          Edit
                        </button>
                        {deck.id && (
                          <button
                            type="button"
                            onClick={() =>
                              handleDelete(
                                deck.id!,
                                deck.name || deck.title || "Deck",
                              )
                            }
                            className="text-rose-500 hover:underline text-xs font-medium cursor-pointer"
                          >
                            Delete
                          </button>
                        )}
                      </div>
                    </td>
                  </tr>
                );
              })
            )}
          </tbody>
        </table>
      </div>

      {/* Form Dialog (All functions available here for mobile & desktop) */}
      {isModalOpen && (
        <div className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-black/40">
          <div className="w-full max-w-md bg-white border border-zinc-200 rounded-lg shadow-lg flex flex-col max-h-[90vh]">
            {/* Modal Header */}
            <div className="flex items-center justify-between px-5 py-3.5 border-b border-zinc-200">
              <h2 className="text-sm font-semibold text-zinc-900">
                {editingDeck ? "Edit Deck" : "Add Deck"}
              </h2>
              <button
                type="button"
                onClick={() => setIsModalOpen(false)}
                className="text-zinc-500 hover:text-zinc-900 p-1 cursor-pointer"
              >
                <X className="w-4 h-4" />
              </button>
            </div>

            {/* Form with all functions */}
            <form onSubmit={handleSave} className="p-5 space-y-4 overflow-y-auto flex-1">
              <div>
                <label className="block text-xs font-medium text-zinc-500 mb-1.5">
                  Name
                </label>
                <input
                  type="text"
                  required
                  placeholder="e.g. Cricket Fever"
                  value={name}
                  onChange={(e) => setName(e.target.value)}
                  className="w-full h-9 px-3 rounded-md bg-white border border-zinc-200 text-sm text-zinc-900 placeholder:text-zinc-400 focus:outline-hidden focus:border-party-orange focus:ring-1 focus:ring-party-orange"
                />
              </div>

              <div>
                <label className="block text-xs font-medium text-zinc-500 mb-1.5">
                  Icon
                </label>
                <div className="flex items-center gap-2">
                  <input
                    type="text"
                    value={icon}
                    onChange={(e) => setIcon(e.target.value)}
                    className="w-16 h-9 px-2 text-center text-base rounded-md bg-white border border-zinc-200 text-zinc-900 focus:outline-hidden focus:border-party-orange focus:ring-1 focus:ring-party-orange"
                  />
                  <div className="flex flex-wrap gap-1">
                    {EMOJI_OPTIONS.slice(0, 8).map((e) => (
                      <button
                        key={e}
                        type="button"
                        onClick={() => setIcon(e)}
                        className={`w-7 h-7 rounded text-sm flex items-center justify-center cursor-pointer border ${
                          icon === e
                            ? "bg-orange-50 border-orange-600 text-orange-600"
                            : "border-zinc-200 hover:bg-zinc-100"
                        }`}
                      >
                        {e}
                      </button>
                    ))}
                  </div>
                </div>
              </div>

              <div>
                <label className="block text-xs font-medium text-zinc-500 mb-1.5">
                  Description
                </label>
                <textarea
                  rows={2}
                  value={description}
                  onChange={(e) => setDescription(e.target.value)}
                  placeholder="Brief description of the deck..."
                  className="w-full p-2.5 rounded-md bg-white border border-zinc-200 text-sm text-zinc-900 placeholder:text-zinc-400 focus:outline-hidden focus:border-party-orange focus:ring-1 focus:ring-party-orange"
                />
              </div>

              <div>
                <div className="flex items-center justify-between mb-1.5">
                  <label className="text-xs font-medium text-zinc-500">
                    Words
                  </label>
                  <span className="text-xs text-zinc-500 font-mono tabular-nums">
                    {parsedWordsCount} word{parsedWordsCount === 1 ? "" : "s"}
                  </span>
                </div>
                <textarea
                  rows={4}
                  value={wordsInput}
                  onChange={(e) => setWordsInput(e.target.value)}
                  placeholder="Sachin Tendulkar, Virat Kohli, MS Dhoni..."
                  className="w-full p-2.5 rounded-md bg-white border border-zinc-200 text-xs font-mono text-zinc-900 placeholder:text-zinc-400 focus:outline-hidden focus:border-party-orange focus:ring-1 focus:ring-party-orange"
                />
                <p className="text-[11px] text-zinc-500 mt-1">
                  Separate words or cards with commas or newlines.
                </p>
              </div>

              {/* Change Sort Order directly in the dialog */}
              <div>
                <div className="flex items-center justify-between mb-1.5">
                  <label className="text-xs font-medium text-zinc-500">
                    Sort Order
                  </label>
                  <span className="text-[11px] text-zinc-500">
                    Lower numbers appear first in the game
                  </span>
                </div>
                <input
                  type="number"
                  value={sortOrder}
                  onChange={(e) => setSortOrder(parseInt(e.target.value) || 0)}
                  className="w-28 h-9 px-3 rounded-md bg-white border border-zinc-200 text-sm text-zinc-900 font-mono focus:outline-hidden focus:border-party-orange focus:ring-1 focus:ring-party-orange"
                />
              </div>

              <div className="space-y-2 pt-1">
                <label className="flex items-center gap-2 text-xs text-zinc-700 cursor-pointer">
                  <input
                    type="checkbox"
                    checked={isAvailable}
                    onChange={(e) => setIsAvailable(e.target.checked)}
                    className="w-4 h-4 rounded border-zinc-300 text-party-orange focus:ring-party-orange"
                  />
                  <span>Active (available to players)</span>
                </label>

                <label className="flex items-center gap-2 text-xs text-zinc-700 cursor-pointer">
                  <input
                    type="checkbox"
                    checked={isTrending}
                    onChange={(e) => setIsTrending(e.target.checked)}
                    className="w-4 h-4 rounded border-zinc-300 text-party-orange focus:ring-party-orange"
                  />
                  <span>Trending</span>
                </label>
              </div>

              {/* Modal Actions (Includes Delete Deck for direct mobile control) */}
              <div className="flex items-center justify-between pt-4 border-t border-zinc-200">
                {editingDeck && editingDeck.id ? (
                  <button
                    type="button"
                    onClick={() => {
                      handleDelete(editingDeck.id!, editingDeck.name || "Deck");
                      setIsModalOpen(false);
                    }}
                    className="h-9 px-3 text-rose-500 hover:bg-rose-50 border border-rose-200 rounded-md text-xs font-medium transition-colors cursor-pointer"
                  >
                    Delete Deck
                  </button>
                ) : (
                  <div />
                )}

                <div className="flex items-center gap-2">
                  <button
                    type="button"
                    onClick={() => setIsModalOpen(false)}
                    className="h-9 px-3 border border-zinc-200 hover:bg-zinc-100 text-xs font-medium text-zinc-500 rounded-md transition-colors cursor-pointer"
                  >
                    Cancel
                  </button>
                  <button
                    type="submit"
                    disabled={saving}
                    className="h-9 px-4 bg-party-orange hover:bg-orange-600 text-white text-xs font-medium rounded-md transition-colors cursor-pointer disabled:opacity-50"
                  >
                    {saving ? "Saving..." : editingDeck ? "Save Changes" : "Create Deck"}
                  </button>
                </div>
              </div>
            </form>
          </div>
        </div>
      )}
    </div>
  );
}
