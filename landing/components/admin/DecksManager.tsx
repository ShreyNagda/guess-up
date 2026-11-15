"use client";

import React, { useState, useEffect } from "react";
import { Plus, RefreshCw, X, Search, Flame, Palette, Lock } from "lucide-react";
import {
  Deck,
  getDecksFromFirestore,
  createDeckInFirestore,
  updateDeckInFirestore,
  deleteDeckFromFirestore,
  getDeckGradientColors,
  generateSlug,
  SLUG_REGEX,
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
  "👑",
  "🎲",
  "🌍",
  "🍕",
];

export type GradientStyleType = "diagonal" | "radial";

export interface DecksManagerProps {
  onDecksChange?: (decks: Deck[]) => void;
}

export function DecksManager({ onDecksChange }: DecksManagerProps = {}) {
  const [decks, setDecks] = useState<Deck[]>([]);
  const [loading, setLoading] = useState(true);
  const [searchTerm, setSearchTerm] = useState("");
  const [isModalOpen, setIsModalOpen] = useState(false);
  const [editingDeck, setEditingDeck] = useState<Deck | null>(null);

  // Form states
  const [name, setName] = useState("");
  const [slugInput, setSlugInput] = useState("");
  const [isManualSlug, setIsManualSlug] = useState(false);
  const [icon, setIcon] = useState("🎬");
  const [description, setDescription] = useState("");
  const [isAvailable, setIsAvailable] = useState(true);
  const [isTrending, setIsTrending] = useState(false);
  const [sortOrder, setSortOrder] = useState(0);
  const [wordsInput, setWordsInput] = useState("");
  const [startColor, setStartColor] = useState("#FFEA00");
  const [endColor, setEndColor] = useState("#FF9100");
  const [gradientStyle, setGradientStyle] =
    useState<GradientStyleType>("diagonal");
  const [saving, setSaving] = useState(false);

  const fetchDecks = async () => {
    setLoading(true);
    const data = await getDecksFromFirestore();
    const sorted = [...data].sort((a, b) => {
      const trendingA = a.isTrending ? 1 : 0;
      const trendingB = b.isTrending ? 1 : 0;
      if (trendingA !== trendingB) return trendingB - trendingA;

      const orderA = typeof a.sortOrder === "number" ? a.sortOrder : 0;
      const orderB = typeof b.sortOrder === "number" ? b.sortOrder : 0;
      if (orderA !== orderB) return orderA - orderB;

      return (a.name || "").localeCompare(b.name || "");
    });
    setDecks(sorted);
    setLoading(false);
    if (onDecksChange) {
      onDecksChange(sorted);
    }
  };

  useEffect(() => {
    fetchDecks();
  }, []);

  const openCreateModal = () => {
    setEditingDeck(null);
    setName("");
    setSlugInput("");
    setIsManualSlug(false);
    setIcon("🎬");
    setDescription("");
    setIsAvailable(true);
    setIsTrending(false);
    setSortOrder(decks.length);
    setWordsInput("");
    setStartColor("#FFEA00");
    setEndColor("#FF9100");
    setGradientStyle("diagonal");
    setIsModalOpen(true);
  };

  const openEditModal = (deck: Deck) => {
    setEditingDeck(deck);
    const deckName = deck.name || deck.title || "";
    const deckWords =
      (deck.words && deck.words.length > 0 ? deck.words : deck.cards) || [];
    setName(deckName);
    setSlugInput(deck.id);
    setIsManualSlug(true);
    setIcon(deck.icon || "🎬");
    setDescription(deck.description || deck.desc || "");
    setIsAvailable(deck.isAvailable !== false);
    setIsTrending(Boolean(deck.isTrending));
    setSortOrder(Number(deck.sortOrder || 0));
    setWordsInput(deckWords.join(", "));

    const [initStart, initEnd] = getDeckGradientColors(deck.gradient);
    setStartColor(initStart);
    setEndColor(initEnd);

    const grad = deck.gradient;
    if (grad && typeof grad === "object" && !Array.isArray(grad)) {
      if (grad.type === "radial") {
        setGradientStyle("radial");
      } else {
        setGradientStyle("diagonal");
      }
    } else {
      setGradientStyle("diagonal");
    }

    setIsModalOpen(true);
  };

  const handleSave = async (e: React.FormEvent<HTMLFormElement>) => {
    e.preventDefault();
    if (!name.trim()) return;

    if (!editingDeck) {
      const finalSlug = slugInput.trim();
      if (!finalSlug || !SLUG_REGEX.test(finalSlug)) {
        alert(
          "Please enter a valid slug ID (lowercase letters, numbers, and hyphens only).",
        );
        return;
      }
      if (decks.some((d) => d.id === finalSlug)) {
        alert(
          `A deck with ID "${finalSlug}" already exists. Please choose a unique ID.`,
        );
        return;
      }
    }

    setSaving(true);
    const wordsArray = wordsInput
      .split(/[\n,]+/)
      .map((c) => c.replace(/"/g, "").trim())
      .filter((c) => c.length > 0);

    const cleanStart = startColor.trim() || "#FFEA00";
    const cleanEnd = endColor.trim() || cleanStart;

    let type = "linear";
    let begin = "topLeft";
    let end = "bottomRight";

    if (gradientStyle === "radial") {
      type = "radial";
      begin = "center";
      end = "center";
    }

    const deckData: any = {
      name: name.trim(),
      description: description.trim(),
      icon: icon.trim() || "🎬",
      isAvailable,
      isTrending,
      sortOrder: Number(sortOrder) || 0,
      words: wordsArray,
      wordsCount: wordsArray.length,
      gradient: {
        type,
        begin,
        end,
        colors: [cleanStart, cleanEnd],
      },
    };

    try {
      if (editingDeck && editingDeck.id) {
        await updateDeckInFirestore(editingDeck.id, deckData);
      } else {
        await createDeckInFirestore({ ...deckData, id: slugInput.trim() });
      }
      setIsModalOpen(false);
      fetchDecks();
    } catch (err: any) {
      console.error("Firestore save deck error:", err);
      alert(
        err?.message ||
          "Failed to save deck to Firestore. Check security rules or console.",
      );
    } finally {
      setSaving(false);
    }
  };

  const handleDelete = async (id: string, deckName: string) => {
    if (
      confirm(
        `Delete deck "${deckName}"? This permanently removes it from the game.`,
      )
    ) {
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
    .split(/[\n,]+/)
    .map((c) => c.replace(/"/g, "").trim())
    .filter((c) => c.length > 0).length;

  return (
    <div className="space-y-4 max-w-7xl mx-auto">
      {/* Header */}
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-3">
        <div>
          <h1 className="text-xl font-bold text-zinc-900 tracking-tight">
            Deck Management
          </h1>
          <p className="text-xs text-zinc-500 mt-0.5">
            Configure Flutter game decks, vocabulary pools, cards, order, and
            gradient styling in real time.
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
            <RefreshCw
              className={`w-3.5 h-3.5 ${loading ? "animate-spin" : ""}`}
            />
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
          placeholder="Filter decks by name or description..."
          value={searchTerm}
          onChange={(e) => setSearchTerm(e.target.value)}
          className="w-full h-9 pl-8 pr-3 rounded-md bg-white border border-zinc-200 text-sm text-zinc-900 placeholder:text-zinc-400 focus:outline-hidden focus:border-party-orange focus:ring-1 focus:ring-party-orange"
        />
        <Search className="w-3.5 h-3.5 text-zinc-400 absolute left-2.5 top-3 pointer-events-none" />
      </div>

      {/* Mobile Screen View */}
      <div className="block md:hidden space-y-2.5">
        {loading ? (
          <div className="bg-white border border-zinc-200 rounded-lg p-6 text-center text-xs text-zinc-500">
            Loading decks from Firestore...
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
            const [gradStart, gradEnd] = getDeckGradientColors(deck.gradient);

            return (
              <div
                key={deck.id || idx}
                onClick={() => openEditModal(deck)}
                className="bg-white border border-zinc-200 rounded-lg p-3.5 flex items-center justify-between active:bg-zinc-100 transition-colors cursor-pointer shadow-2xs"
              >
                <div className="flex items-center gap-3 min-w-0">
                  <div
                    className="w-10 h-10 rounded-lg flex items-center justify-center text-xl shrink-0 shadow-2xs text-white"
                    style={{
                      background: `linear-gradient(135deg, ${gradStart}, ${gradEnd})`,
                    }}
                  >
                    <span>{deck.icon || "🎬"}</span>
                  </div>
                  <div className="min-w-0">
                    <div className="font-semibold text-sm text-zinc-900 truncate flex items-center gap-1.5">
                      <span>{deck.name || deck.title}</span>
                      {deck.isTrending && (
                        <span className="inline-flex items-center gap-0.5 text-[10px] font-bold text-amber-600 bg-amber-50 px-1.5 py-0.5 rounded border border-amber-200">
                          <Flame className="w-2.5 h-2.5 fill-amber-500" />
                          Trending
                        </span>
                      )}
                    </div>
                    <div className="flex flex-wrap items-center gap-2 mt-0.5 text-xs text-zinc-500">
                      <span className="font-mono font-medium text-zinc-900">
                        Order #{deck.sortOrder ?? idx}
                      </span>
                      <span>•</span>
                      <span>{wordsCount} words</span>
                      <span>•</span>
                      {isActive ? (
                        <span className="text-emerald-500 font-medium">
                          ● Active
                        </span>
                      ) : (
                        <span className="text-zinc-500 font-medium">
                          ● Inactive
                        </span>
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

      {/* Desktop Data Table */}
      <div className="hidden md:block bg-white border border-zinc-200 rounded-lg overflow-hidden shadow-2xs">
        <table className="w-full border-collapse text-sm">
          <thead>
            <tr className="text-left border-b border-zinc-200 text-xs font-medium text-zinc-500 bg-zinc-50/70">
              <th className="px-4 py-2.5">Deck</th>
              <th className="px-4 py-2.5">Theme Gradient</th>
              <th className="px-4 py-2.5">Words</th>
              <th className="px-4 py-2.5">Sort Order</th>
              <th className="px-4 py-2.5">Status</th>
              <th className="px-4 py-2.5 text-right">Actions</th>
            </tr>
          </thead>
          <tbody>
            {loading ? (
              <tr>
                <td
                  colSpan={6}
                  className="px-4 py-8 text-center text-xs text-zinc-500"
                >
                  Loading decks...
                </td>
              </tr>
            ) : filteredDecks.length === 0 ? (
              <tr>
                <td
                  colSpan={6}
                  className="px-4 py-8 text-center text-xs text-zinc-500"
                >
                  No decks found matching filter.
                </td>
              </tr>
            ) : (
              filteredDecks.map((deck, idx) => {
                const wordsCount =
                  deck.wordsCount ?? (deck.words || deck.cards || []).length;
                const isActive = deck.isAvailable !== false;
                const [gradStart, gradEnd] = getDeckGradientColors(
                  deck.gradient,
                );

                return (
                  <tr
                    key={deck.id || deck.name}
                    className="border-b border-zinc-100 hover:bg-zinc-50/80 transition-colors"
                  >
                    {/* Name Column */}
                    <td className="px-4 py-3 text-zinc-900">
                      <div className="flex items-center gap-2.5">
                        <span className="text-xl shrink-0">
                          {deck.icon || "🎬"}
                        </span>
                        <div className="min-w-0">
                          <div className="font-semibold text-sm text-zinc-900 flex items-center gap-1.5">
                            <span>{deck.name || deck.title}</span>
                            {deck.isTrending && (
                              <span className="inline-flex items-center gap-0.5 text-[10px] font-bold text-amber-600 bg-amber-50 px-1.5 py-0.5 rounded border border-amber-200">
                                <Flame className="w-2.5 h-2.5 fill-amber-500" />
                                Trending
                              </span>
                            )}
                          </div>
                          {(deck.description || deck.desc) && (
                            <div className="text-xs text-zinc-500 truncate max-w-md">
                              {deck.description || deck.desc}
                            </div>
                          )}
                        </div>
                      </div>
                    </td>

                    {/* Gradient Swatch Column */}
                    <td className="px-4 py-3">
                      <div className="flex items-center gap-2">
                        <div
                          className="w-12 h-6 rounded-md shadow-2xs border border-black/10 shrink-0"
                          style={{
                            background: `linear-gradient(135deg, ${gradStart}, ${gradEnd})`,
                          }}
                        />
                        <span className="font-mono text-[11px] text-zinc-500">
                          {gradStart} → {gradEnd}
                        </span>
                      </div>
                    </td>

                    {/* Words Column */}
                    <td className="px-4 py-3 text-xs text-zinc-700 font-mono tabular-nums">
                      {wordsCount} words
                    </td>

                    {/* Sort Order Column */}
                    <td className="px-4 py-3 text-xs text-zinc-600 font-mono tabular-nums font-semibold">
                      #{deck.sortOrder ?? idx}
                    </td>

                    {/* Status Column */}
                    <td className="px-4 py-3">
                      <div className="flex items-center gap-2">
                        {isActive ? (
                          <span className="text-emerald-600 text-xs font-medium">
                            ● Active
                          </span>
                        ) : (
                          <span className="text-zinc-500 text-xs font-medium">
                            ● Inactive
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

      {/* Edit / Create Deck Modal Form */}
      {isModalOpen && (
        <div className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-black/40 backdrop-blur-xs">
          <div className="w-full max-w-lg bg-white border border-zinc-200 rounded-xl shadow-xl flex flex-col max-h-[92vh]">
            {/* Modal Header */}
            <div className="flex items-center justify-between px-5 py-3.5 border-b border-zinc-200">
              <h2 className="text-sm font-bold text-zinc-900">
                {editingDeck ? "Edit Game Deck" : "Create New Deck"}
              </h2>
              <button
                type="button"
                onClick={() => setIsModalOpen(false)}
                className="text-zinc-500 hover:text-zinc-900 p-1 cursor-pointer"
              >
                <X className="w-4 h-4" />
              </button>
            </div>

            {/* Modal Form */}
            <form
              onSubmit={handleSave}
              className="p-5 space-y-4 overflow-y-auto flex-1 text-xs"
            >
              {/* Live Preview Card */}
              <div
                className="p-4 rounded-xl text-white shadow-md transition-all duration-300 relative overflow-hidden"
                style={{
                  background: `linear-gradient(135deg, ${startColor}, ${endColor})`,
                }}
              >
                <div className="flex items-center justify-between">
                  <div className="flex items-center gap-2.5">
                    <span className="text-3xl drop-shadow-sm">
                      {icon || "🎬"}
                    </span>
                    <div>
                      <div className="font-extrabold text-base drop-shadow-xs">
                        {name || "Untitled Deck"}
                      </div>
                      <div className="text-[11px] opacity-90 font-medium">
                        {parsedWordsCount} words · Order #{sortOrder}
                      </div>
                    </div>
                  </div>
                  {isTrending && (
                    <span className="bg-white/20 backdrop-blur-xs px-2 py-0.5 rounded-full text-[10px] font-bold uppercase tracking-wider flex items-center gap-1 border border-white/30">
                      <Flame className="w-3 h-3 fill-white" />
                      Trending
                    </span>
                  )}
                </div>
                {description && (
                  <p className="mt-2 text-[11px] opacity-85 line-clamp-2 leading-relaxed">
                    {description}
                  </p>
                )}
              </div>

              {/* Deck Name */}
              <div>
                <label className="block font-semibold text-zinc-700 mb-1">
                  Deck Name <span className="text-rose-500">*</span>
                </label>
                <input
                  type="text"
                  required
                  placeholder="e.g. Cricket Legends, Bollywood Classics..."
                  value={name}
                  onChange={(e) => {
                    setName(e.target.value);
                    if (!isManualSlug && !editingDeck) {
                      setSlugInput(generateSlug(e.target.value));
                    }
                  }}
                  className="w-full h-9 px-3 rounded-md bg-white border border-zinc-200 text-sm text-zinc-900 placeholder:text-zinc-400 focus:outline-hidden focus:border-party-orange focus:ring-1 focus:ring-party-orange"
                />
              </div>

              {/* Slug / Deck ID Field */}
              {editingDeck ? (
                <div>
                  <div className="flex items-center justify-between mb-1">
                    <label className="font-semibold text-zinc-700 flex items-center gap-1.5">
                      <span>Deck Slug ID</span>
                      <span className="bg-zinc-100 text-zinc-600 px-1.5 py-0.5 rounded text-[10px] font-mono flex items-center gap-1 border border-zinc-200">
                        <Lock className="w-2.5 h-2.5" /> Immutable
                      </span>
                    </label>
                    <span className="text-[11px] font-mono text-zinc-500 font-bold bg-zinc-100 px-1.5 py-0.5 rounded border border-zinc-200">
                      v{editingDeck.version || 1}
                    </span>
                  </div>
                  <input
                    type="text"
                    disabled
                    value={editingDeck.id}
                    className="w-full h-9 px-3 rounded-md bg-zinc-100 border border-zinc-200 text-xs font-mono text-zinc-500 cursor-not-allowed select-all"
                  />
                  <p className="text-[10px] text-zinc-400 mt-1">
                    Slug IDs are immutable post-creation to ensure uninterrupted
                    client sync.
                  </p>
                </div>
              ) : (
                <div>
                  <div className="flex items-center justify-between mb-1">
                    <label className="font-semibold text-zinc-700">
                      Deck Slug ID <span className="text-rose-500">*</span>
                    </label>
                    <span className="text-[10px] text-zinc-400 font-mono">
                      lowercase, hyphens only
                    </span>
                  </div>
                  <input
                    type="text"
                    required
                    placeholder="e.g. bollywood-buff"
                    value={slugInput}
                    onChange={(e) => {
                      setIsManualSlug(true);
                      setSlugInput(
                        e.target.value.toLowerCase().replace(/[^a-z0-9-]/g, ""),
                      );
                    }}
                    className={`w-full h-9 px-3 rounded-md border text-xs font-mono placeholder:text-zinc-400 focus:outline-hidden ${
                      !slugInput ||
                      !SLUG_REGEX.test(slugInput) ||
                      decks.some((d) => d.id === slugInput)
                        ? "border-rose-300 bg-rose-50/40 text-rose-900 focus:border-rose-500"
                        : "border-zinc-200 bg-white text-zinc-900 focus:border-orange-500"
                    }`}
                  />
                  {slugInput && !SLUG_REGEX.test(slugInput) && (
                    <p className="text-[10px] text-rose-600 mt-1">
                      Invalid slug shape. Must match ^[a-z0-9]+(-[a-z0-9]+)*$.
                    </p>
                  )}
                  {decks.some((d) => d.id === slugInput) && (
                    <p className="text-[10px] text-rose-600 mt-1">
                      A deck with this ID already exists.
                    </p>
                  )}
                </div>
              )}

              {/* Icon Emoji Selection */}
              <div>
                <label className="block font-semibold text-zinc-700 mb-1">
                  Icon (Emoji)
                </label>
                <div className="flex items-center gap-2">
                  <input
                    type="text"
                    value={icon}
                    onChange={(e) => setIcon(e.target.value)}
                    className="w-14 h-9 px-1 text-center text-lg rounded-md bg-white border border-zinc-200 text-zinc-900 focus:outline-hidden focus:border-party-orange focus:ring-1 focus:ring-party-orange"
                  />
                  <div className="flex flex-wrap gap-1 flex-1">
                    {EMOJI_OPTIONS.map((e) => (
                      <button
                        key={e}
                        type="button"
                        onClick={() => setIcon(e)}
                        className={`w-7 h-7 rounded text-sm flex items-center justify-center cursor-pointer border transition-colors ${
                          icon === e
                            ? "bg-orange-50 border-orange-600 text-orange-600 scale-105"
                            : "border-zinc-200 hover:bg-zinc-100"
                        }`}
                      >
                        {e}
                      </button>
                    ))}
                  </div>
                </div>
              </div>

              {/* Gradient Styling */}
              <div className="p-3 bg-zinc-50 border border-zinc-200 rounded-lg space-y-2.5">
                <div className="flex items-center justify-between">
                  <span className="font-semibold text-zinc-800 flex items-center gap-1.5 text-xs">
                    <Palette className="w-3.5 h-3.5 text-zinc-500" />
                    Theme Gradient
                  </span>
                  {/* Live Mini Preview Swatch */}
                  <div
                    className="w-16 h-5 rounded border border-black/10 shadow-2xs"
                    style={{
                      background:
                        gradientStyle === "radial"
                          ? `radial-gradient(circle, ${startColor}, ${endColor})`
                          : `linear-gradient(135deg, ${startColor}, ${endColor})`,
                    }}
                  />
                </div>

                {/* Gradient Type Selector (Radio Chips) */}
                <div>
                  <label className="block text-[11px] text-zinc-500 mb-1.5 font-medium">
                    Gradient Type / Direction
                  </label>
                  <div className="grid grid-cols-2 sm:grid-cols-4 gap-1.5">
                    {[
                      { id: "linear", label: "Linear" },
                      { id: "radial", label: "Radial" },
                    ].map((opt) => {
                      const isSelected = gradientStyle === opt.id;
                      return (
                        <button
                          key={opt.id}
                          type="button"
                          onClick={() =>
                            setGradientStyle(opt.id as GradientStyleType)
                          }
                          className={`px-2.5 py-1.5 rounded-md text-xs font-semibold border flex items-center justify-center gap-1.5 cursor-pointer transition-all ${
                            isSelected
                              ? "bg-amber-50 border-amber-500 text-amber-900 shadow-2xs"
                              : "bg-white border-zinc-200 text-zinc-600 hover:bg-zinc-100"
                          }`}
                        >
                          <input
                            type="radio"
                            name="gradientStyle"
                            checked={isSelected}
                            onChange={() =>
                              setGradientStyle(opt.id as GradientStyleType)
                            }
                            className="w-3 h-3 text-amber-600 focus:ring-0 cursor-pointer"
                          />
                          <span>{opt.label}</span>
                        </button>
                      );
                    })}
                  </div>
                </div>

                {/* Custom Hex Inputs */}
                <div className="grid grid-cols-2 gap-2 pt-1">
                  <div>
                    <label className="block text-[11px] text-zinc-500 mb-0.5">
                      Start Color
                    </label>
                    <div className="flex items-center gap-1.5">
                      <input
                        type="color"
                        value={
                          startColor.startsWith("#") ? startColor : "#FFEA00"
                        }
                        onChange={(e) =>
                          setStartColor(e.target.value.toUpperCase())
                        }
                        className="w-8 h-8 rounded border border-zinc-200 cursor-pointer p-0.5"
                      />
                      <input
                        type="text"
                        value={startColor}
                        onChange={(e) => setStartColor(e.target.value)}
                        placeholder="#FFEA00"
                        className="w-full h-8 px-2 rounded font-mono text-xs border border-zinc-200 focus:outline-hidden focus:border-party-orange"
                      />
                    </div>
                  </div>

                  <div>
                    <label className="block text-[11px] text-zinc-500 mb-0.5">
                      End Color
                    </label>
                    <div className="flex items-center gap-1.5">
                      <input
                        type="color"
                        value={endColor.startsWith("#") ? endColor : "#FF9100"}
                        onChange={(e) =>
                          setEndColor(e.target.value.toUpperCase())
                        }
                        className="w-8 h-8 rounded border border-zinc-200 cursor-pointer p-0.5"
                      />
                      <input
                        type="text"
                        value={endColor}
                        onChange={(e) => setEndColor(e.target.value)}
                        placeholder="#FF9100"
                        className="w-full h-8 px-2 rounded font-mono text-xs border border-zinc-200 focus:outline-hidden focus:border-party-orange"
                      />
                    </div>
                  </div>
                </div>
              </div>

              {/* Description */}
              <div>
                <label className="block font-semibold text-zinc-700 mb-1">
                  Description
                </label>
                <textarea
                  rows={2}
                  value={description}
                  onChange={(e) => setDescription(e.target.value)}
                  placeholder="Short description displayed on deck cards in Flutter..."
                  className="w-full p-2.5 rounded-md bg-white border border-zinc-200 text-xs text-zinc-900 placeholder:text-zinc-400 focus:outline-hidden focus:border-party-orange focus:ring-1 focus:ring-party-orange"
                />
              </div>

              {/* Words Pool */}
              <div>
                <div className="flex items-center justify-between mb-1">
                  <label className="font-semibold text-zinc-700">
                    Words Pool
                  </label>
                  <span className="font-mono text-zinc-500">
                    {parsedWordsCount} word{parsedWordsCount === 1 ? "" : "s"}
                  </span>
                </div>
                <textarea
                  rows={5}
                  value={wordsInput}
                  onChange={(e) => setWordsInput(e.target.value)}
                  placeholder="MS Dhoni, Virat Kohli, Sachin Tendulkar, Rohit Sharma..."
                  className="w-full p-2.5 rounded-md bg-white border border-zinc-200 text-xs font-mono text-zinc-900 placeholder:text-zinc-400 focus:outline-hidden focus:border-party-orange focus:ring-1 focus:ring-party-orange"
                />
                <p className="text-[11px] text-zinc-500 mt-1">
                  Separate cards or phrases with commas or newlines.
                </p>
              </div>

              {/* Sort Order */}
              <div>
                <div className="flex items-center justify-between mb-1">
                  <label className="font-semibold text-zinc-700">
                    Sort Order
                  </label>
                  <span className="text-[11px] text-zinc-500">
                    Lower numbers display first (e.g. 0, 1, 2...)
                  </span>
                </div>
                <input
                  type="number"
                  value={sortOrder}
                  onChange={(e) => setSortOrder(parseInt(e.target.value) || 0)}
                  className="w-28 h-8 px-2.5 rounded-md bg-white border border-zinc-200 text-xs text-zinc-900 font-mono focus:outline-hidden focus:border-party-orange focus:ring-1 focus:ring-party-orange"
                />
              </div>

              {/* Flags (isAvailable & isTrending) */}
              <div className="space-y-2 pt-1 border-t border-zinc-100">
                <label className="flex items-center gap-2 text-zinc-800 cursor-pointer">
                  <input
                    type="checkbox"
                    checked={isAvailable}
                    onChange={(e) => setIsAvailable(e.target.checked)}
                    className="w-4 h-4 rounded border-zinc-300 text-party-orange focus:ring-party-orange"
                  />
                  <span className="font-medium">
                    Active (Visible to Flutter mobile players)
                  </span>
                </label>

                <label className="flex items-center gap-2 text-zinc-800 cursor-pointer">
                  <input
                    type="checkbox"
                    checked={isTrending}
                    onChange={(e) => setIsTrending(e.target.checked)}
                    className="w-4 h-4 rounded border-zinc-300 text-party-orange focus:ring-party-orange"
                  />
                  <span className="font-medium flex items-center gap-1">
                    <Flame className="w-3.5 h-3.5 fill-amber-500 text-amber-500" />
                    Trending (Featured at the top with 🔥 badge in app)
                  </span>
                </label>
              </div>

              {/* Modal Actions */}
              <div className="flex items-center justify-between pt-4 border-t border-zinc-200">
                {editingDeck && editingDeck.id ? (
                  <button
                    type="button"
                    onClick={() => {
                      handleDelete(editingDeck.id!, editingDeck.name || "Deck");
                      setIsModalOpen(false);
                    }}
                    className="h-8 px-3 text-rose-500 hover:bg-rose-50 border border-rose-200 rounded-md text-xs font-medium transition-colors cursor-pointer"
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
                    className="h-8 px-3 border border-zinc-200 hover:bg-zinc-100 text-xs font-medium text-zinc-500 rounded-md transition-colors cursor-pointer"
                  >
                    Cancel
                  </button>
                  <button
                    type="submit"
                    disabled={saving}
                    className="h-8 px-4 bg-party-orange hover:bg-orange-600 text-white text-xs font-medium rounded-md transition-colors cursor-pointer disabled:opacity-50"
                  >
                    {saving
                      ? "Saving..."
                      : editingDeck
                        ? "Save Changes"
                        : "Create Deck"}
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
