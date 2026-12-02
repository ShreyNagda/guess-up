import {
  collection,
  getDocs,
  getDoc,
  doc,
  setDoc,
  deleteDoc,
  runTransaction,
  serverTimestamp,
} from "firebase/firestore";
import { getDb } from "./firebase";

export const SLUG_REGEX = /^[a-z0-9]+(-[a-z0-9]+)*$/;

export interface DeckGradient {
  type: "linear" | "radial";
  begin: string;
  end: string;
  colors: string[];
  stops?: number[] | null;
}

export interface Deck {
  id: string;
  name: string;
  description: string;
  icon: string;
  color?: string;
  isAvailable: boolean;
  isTrending: boolean;
  sortOrder: number;
  words: string[];
  wordsCount: number;
  version: number;
  gradient?: DeckGradient | string[];
  updatedAt?: any;

  // Compatibility aliases
  title?: string;
  cards?: string[];
  desc?: string;
}

export interface ManifestEntry {
  version: number;
  wordsCount?: number;
  updatedAt?: any;
}

export interface DeckVersionsManifest {
  versions: Record<string, ManifestEntry | number>;
  lastUpdatedAt?: any;
  schemaVersion?: number;
}

export const DEFAULT_DECK_COLOR = "#D97706";

export function getDeckColor(
  deckOrGradient?: Deck | DeckGradient | string[],
): string {
  if (!deckOrGradient) return DEFAULT_DECK_COLOR;
  if (typeof deckOrGradient === "object" && !Array.isArray(deckOrGradient) && "name" in deckOrGradient) {
    if (deckOrGradient.color && deckOrGradient.color.trim().length > 0) {
      return deckOrGradient.color.trim();
    }
    return getDeckColor(deckOrGradient.gradient);
  }
  if (Array.isArray(deckOrGradient)) {
    return deckOrGradient[0] || DEFAULT_DECK_COLOR;
  }
  if (Array.isArray(deckOrGradient.colors) && deckOrGradient.colors.length > 0) {
    return deckOrGradient.colors[0] || DEFAULT_DECK_COLOR;
  }
  return DEFAULT_DECK_COLOR;
}

export function toneDownHexColor(hex: string, amount = 0.25): string {
  const clean = hex.replace(/^#/, "").trim();
  const full =
    clean.length === 3
      ? clean
          .split("")
          .map((c) => c + c)
          .join("")
      : clean.length === 8
        ? clean.slice(2)
        : clean;

  if (!/^[0-9a-fA-F]{6}$/.test(full)) {
    return "#A35905";
  }

  const r = Math.max(
    0,
    Math.min(255, Math.round(parseInt(full.slice(0, 2), 16) * (1 - amount))),
  );
  const g = Math.max(
    0,
    Math.min(255, Math.round(parseInt(full.slice(2, 4), 16) * (1 - amount))),
  );
  const b = Math.max(
    0,
    Math.min(255, Math.round(parseInt(full.slice(4, 6), 16) * (1 - amount))),
  );

  return `#${[r, g, b]
    .map((v) => v.toString(16).padStart(2, "0"))
    .join("")
    .toUpperCase()}`;
}

export function getDeckCommonGradient(baseColor: string): string {
  const toned = toneDownHexColor(baseColor, 0.25);
  return `linear-gradient(135deg, ${baseColor} 0%, ${toned} 100%)`;
}

export function getDeckGradientColors(
  gradient?: DeckGradient | string[],
): [string, string] {
  const base = getDeckColor(gradient);
  return [base, toneDownHexColor(base, 0.25)];
}

export function generateSlug(name: string): string {
  return (
    name
      .toLowerCase()
      .trim()
      .replace(/[^a-z0-9]+/g, "-")
      .replace(/^-+|-+$/g, "") || "deck"
  );
}

export async function getDecksFromFirestore(): Promise<Deck[]> {
  try {
    const db = getDb();
    let snapshot = await getDocs(collection(db, "decks"));

    // Fallback to legacy categories collection during transition if decks is empty
    if (snapshot.empty) {
      try {
        const legacySnap = await getDocs(collection(db, "categories"));
        if (!legacySnap.empty) {
          snapshot = legacySnap;
        }
      } catch (_) {}
    }

    const mapped: Deck[] = snapshot.docs.map((docSnap) => {
      const data = docSnap.data();
      const nameVal = data.name || data.title || "Untitled Deck";
      const descVal = data.description || data.desc || "";
      const wordsList =
        Array.isArray(data.words) && data.words.length > 0
          ? data.words
          : Array.isArray(data.cards)
            ? data.cards
            : [];
      const cleanWords = wordsList
        .map((w: any) => String(w).replace(/"/g, "").trim())
        .filter((w: string) => w.length > 0);

      const countVal =
        typeof data.wordsCount === "number"
          ? data.wordsCount
          : cleanWords.length;

      let parsedGradient: DeckGradient | string[] | undefined = undefined;
      if (data.gradient && typeof data.gradient === "object") {
        if (Array.isArray(data.gradient)) {
          parsedGradient = data.gradient.map((c: any) => String(c).trim()).filter((c: string) => c.length > 0);
        } else if (Array.isArray(data.gradient.colors)) {
          parsedGradient = {
            type: data.gradient.type === "radial" ? "radial" : "linear",
            begin: data.gradient.begin || "topLeft",
            end: data.gradient.end || "bottomRight",
            colors: data.gradient.colors,
            stops: data.gradient.stops || null,
          };
        }
      }

      const verVal = typeof data.version === "number" ? data.version : 1;

      return {
        id: docSnap.id,
        name: nameVal,
        title: nameVal,
        icon: data.icon || "🎬",
        description: descVal,
        desc: descVal,
        words: cleanWords,
        cards: cleanWords,
        wordsCount: countVal,
        version: verVal,
        color:
          typeof data.color === "string" && data.color.trim().length > 0
            ? data.color.trim()
            : undefined,
        gradient: parsedGradient,
        isAvailable:
          data.isAvailable !== undefined ? Boolean(data.isAvailable) : true,
        isTrending: Boolean(data.isTrending),
        sortOrder: Number(data.sortOrder || 0),
        updatedAt: data.updatedAt,
      };
    });

    return mapped.sort((a, b) => {
      if (a.isTrending !== b.isTrending) return a.isTrending ? -1 : 1;
      const orderA = typeof a.sortOrder === "number" ? a.sortOrder : 0;
      const orderB = typeof b.sortOrder === "number" ? b.sortOrder : 0;
      if (orderA !== orderB) return orderA - orderB;
      return (a.name || "").localeCompare(b.name || "");
    });
  } catch (error: any) {
    console.warn("Firestore get decks warning:", error?.message || error);
    return [];
  }
}

export async function createDeckInFirestore(
  deck: Omit<Deck, "id" | "version"> & { id?: string },
): Promise<Deck> {
  const db = getDb();
  const rawName = (deck.name || deck.title || "Untitled Deck").trim();
  const candidateId = deck.id?.trim() ? generateSlug(deck.id) : generateSlug(rawName);

  if (!SLUG_REGEX.test(candidateId)) {
    throw new Error(`Invalid slug ID "${candidateId}". ID must contain only lowercase letters, numbers, and hyphens.`);
  }

  const iconVal = deck.icon || "🎬";
  const descVal = (deck.description || deck.desc || "").trim();
  const wordsList =
    Array.isArray(deck.words) && deck.words.length > 0
      ? deck.words
      : Array.isArray(deck.cards)
        ? deck.cards
        : [];
  const cleanWords = wordsList
    .map((w) => String(w).replace(/"/g, "").trim())
    .filter((w) => w.length > 0);

  const deckRef = doc(db, "decks", candidateId);
  const manifestRef = doc(db, "metadata", "deck_versions");

  return await runTransaction(db, async (tx) => {
    const existingDoc = await tx.get(deckRef);
    if (existingDoc.exists()) {
      throw new Error(`Deck with ID "${candidateId}" already exists. Please choose a unique name or slug.`);
    }

    const manifestDoc = await tx.get(manifestRef);
    const manifestData = manifestDoc.exists()
      ? (manifestDoc.data() as DeckVersionsManifest)
      : { versions: {} };
    const versions = { ...(manifestData.versions || {}) };

    const payload: Record<string, any> = {
      name: rawName,
      description: descVal,
      icon: iconVal,
      isAvailable: deck.isAvailable !== false,
      isTrending: Boolean(deck.isTrending),
      sortOrder: Number(deck.sortOrder || 0),
      words: cleanWords,
      wordsCount: cleanWords.length,
      version: 1,
      updatedAt: serverTimestamp(),
    };

    if (deck.color) {
      payload.color = deck.color;
    } else if (deck.gradient) {
      payload.gradient = deck.gradient;
    }

    tx.set(deckRef, payload);

    versions[candidateId] = {
      version: 1,
      wordsCount: cleanWords.length,
      updatedAt: serverTimestamp(),
    };

    tx.set(
      manifestRef,
      {
        schemaVersion: 2,
        versions,
        lastUpdatedAt: serverTimestamp(),
      },
      { merge: true },
    );

    return {
      id: candidateId,
      name: rawName,
      description: descVal,
      icon: iconVal,
      isAvailable: deck.isAvailable !== false,
      isTrending: Boolean(deck.isTrending),
      sortOrder: Number(deck.sortOrder || 0),
      words: cleanWords,
      wordsCount: cleanWords.length,
      version: 1,
      color: deck.color,
      gradient: deck.gradient,
    };
  });
}

export async function updateDeckInFirestore(
  id: string,
  deck: Partial<Deck>,
): Promise<void> {
  const db = getDb();
  const deckRef = doc(db, "decks", id);
  const manifestRef = doc(db, "metadata", "deck_versions");

  await runTransaction(db, async (tx) => {
    const deckDoc = await tx.get(deckRef);
    if (!deckDoc.exists()) {
      throw new Error(`Deck "${id}" does not exist in Firestore.`);
    }

    const currentData = deckDoc.data();
    const currentVersion =
      typeof currentData.version === "number" ? currentData.version : 1;
    const newVersion = currentVersion + 1;

    const manifestDoc = await tx.get(manifestRef);
    const manifestData = manifestDoc.exists()
      ? (manifestDoc.data() as DeckVersionsManifest)
      : { versions: {} };
    const versions = { ...(manifestData.versions || {}) };

    const wordsList = Array.isArray(deck.words)
      ? deck.words
      : Array.isArray(deck.cards)
        ? deck.cards
        : currentData.words || [];
    const cleanWords = wordsList
      .map((w: any) => String(w).replace(/"/g, "").trim())
      .filter((w: string) => w.length > 0);

    const payload: Record<string, any> = {
      name: (deck.name ?? currentData.name ?? "Untitled Deck").trim(),
      description: (deck.description ?? currentData.description ?? "").trim(),
      icon: (deck.icon ?? currentData.icon ?? "🎬").trim(),
      isAvailable:
        deck.isAvailable !== undefined
          ? Boolean(deck.isAvailable)
          : Boolean(currentData.isAvailable),
      isTrending:
        deck.isTrending !== undefined
          ? Boolean(deck.isTrending)
          : Boolean(currentData.isTrending),
      sortOrder:
        typeof deck.sortOrder === "number"
          ? deck.sortOrder
          : currentData.sortOrder || 0,
      words: cleanWords,
      wordsCount: cleanWords.length,
      version: newVersion,
      updatedAt: serverTimestamp(),
    };

    if (deck.color) {
      payload.color = deck.color;
    } else if (deck.gradient) {
      payload.gradient = deck.gradient;
    } else if (currentData.color) {
      payload.color = currentData.color;
    } else if (currentData.gradient) {
      payload.gradient = currentData.gradient;
    }

    tx.set(deckRef, payload);

    versions[id] = {
      version: newVersion,
      wordsCount: cleanWords.length,
      updatedAt: serverTimestamp(),
    };

    tx.set(
      manifestRef,
      {
        schemaVersion: 2,
        versions,
        lastUpdatedAt: serverTimestamp(),
      },
      { merge: true },
    );
  });
}

export async function deleteDeckFromFirestore(id: string): Promise<void> {
  const db = getDb();
  const deckRef = doc(db, "decks", id);
  const manifestRef = doc(db, "metadata", "deck_versions");

  await runTransaction(db, async (tx) => {
    const deckDoc = await tx.get(deckRef);
    if (deckDoc.exists()) {
      tx.delete(deckRef);
    }

    const manifestDoc = await tx.get(manifestRef);
    if (manifestDoc.exists()) {
      const manifestData = manifestDoc.data() as DeckVersionsManifest;
      const versions = { ...(manifestData.versions || {}) };
      delete versions[id];
      tx.set(
        manifestRef,
        {
          schemaVersion: 2,
          versions,
          lastUpdatedAt: serverTimestamp(),
        },
        { merge: true },
      );
    }
  });
}

export async function rebuildManifestInFirestore(): Promise<{ deckCount: number }> {
  const db = getDb();
  const snapshot = await getDocs(collection(db, "decks"));
  const versions: Record<string, ManifestEntry> = {};

  snapshot.docs.forEach((docSnap) => {
    const data = docSnap.data();
    const ver = typeof data.version === "number" ? data.version : 1;
    const wordsCount = Array.isArray(data.words)
      ? data.words.length
      : typeof data.wordsCount === "number"
        ? data.wordsCount
        : 0;

    versions[docSnap.id] = {
      version: ver,
      wordsCount,
      updatedAt: data.updatedAt || serverTimestamp(),
    };
  });

  const manifestRef = doc(db, "metadata", "deck_versions");
  await setDoc(manifestRef, {
    schemaVersion: 2,
    versions,
    lastUpdatedAt: serverTimestamp(),
  });

  return { deckCount: snapshot.size };
}

export interface MigrationResult {
  migratedCount: number;
  slugs: string[];
  renamedSlugs: Record<string, string>;
  manifestResult: { deckCount: number };
}

export async function migrateCategoriesToDecks(): Promise<MigrationResult> {
  const db = getDb();
  const catSnapshot = await getDocs(collection(db, "categories"));
  if (catSnapshot.empty) {
    throw new Error("No documents found in 'categories' collection to migrate.");
  }

  const usedSlugs = new Set<string>();
  const renamedSlugs: Record<string, string> = {};
  const migratedSlugs: string[] = [];

  for (const docSnap of catSnapshot.docs) {
    const data = docSnap.data();
    const originalId = docSnap.id;
    const candidateName = data.name || data.title || originalId;
    const baseSlug = generateSlug(candidateName);

    let finalSlug = baseSlug;
    let suffix = 2;
    while (usedSlugs.has(finalSlug)) {
      finalSlug = `${baseSlug}-${suffix}`;
      suffix++;
    }
    usedSlugs.add(finalSlug);

    if (finalSlug !== originalId) {
      renamedSlugs[originalId] = finalSlug;
    }
    migratedSlugs.push(finalSlug);

    // Normalize gradient
    let gradient: DeckGradient;
    if (
      data.gradient &&
      typeof data.gradient === "object" &&
      !Array.isArray(data.gradient) &&
      Array.isArray(data.gradient.colors) &&
      data.gradient.colors.length > 0
    ) {
      gradient = {
        type: data.gradient.type === "radial" ? "radial" : "linear",
        begin: data.gradient.begin || "topLeft",
        end: data.gradient.end || "bottomRight",
        colors: data.gradient.colors,
        stops: data.gradient.stops || null,
      };
    } else {
      const [c1, c2] = getDeckGradientColors(data.gradient);
      gradient = {
        type: "linear",
        begin: "topLeft",
        end: "bottomRight",
        colors: [c1, c2],
        stops: null,
      };
    }

    const words: string[] = Array.isArray(data.words)
      ? data.words
      : Array.isArray(data.cards)
        ? data.cards
        : [];

    const deckData = {
      id: finalSlug,
      name: data.name || data.title || "Untitled Deck",
      description: data.description || data.desc || "",
      icon: data.icon || "🎬",
      isAvailable:
        typeof data.isAvailable === "boolean" ? data.isAvailable : true,
      isTrending:
        typeof data.isTrending === "boolean" ? data.isTrending : false,
      sortOrder: typeof data.sortOrder === "number" ? data.sortOrder : 0,
      words,
      wordsCount: words.length,
      version: 1,
      gradient,
      updatedAt: serverTimestamp(),
    };

    await setDoc(doc(db, "decks", finalSlug), deckData);
  }

  // Rebuild manifest after all decks are migrated
  const manifestResult = await rebuildManifestInFirestore();

  return {
    migratedCount: catSnapshot.size,
    slugs: migratedSlugs,
    renamedSlugs,
    manifestResult,
  };
}

export interface AppRemoteConfig {
  latestVersion: string;
  latestBuild: number;
  minRequiredBuild: number;
  forceUpdate: boolean;
  title: string;
  message: string;
  playStoreUrl?: string;
  updatedAt?: any;
}

export async function getAppConfigFromFirestore(): Promise<AppRemoteConfig | null> {
  try {
    const db = getDb();
    const docRef = doc(db, "metadata", "app_config");
    const docSnap = await getDoc(docRef);
    if (!docSnap.exists()) return null;
    return docSnap.data() as AppRemoteConfig;
  } catch (e) {
    console.warn("Error fetching app config from Firestore:", e);
    return null;
  }
}

export async function updateAppConfigInFirestore(
  config: Partial<AppRemoteConfig>,
): Promise<void> {
  const db = getDb();
  const docRef = doc(db, "metadata", "app_config");
  await setDoc(
    docRef,
    {
      ...config,
      updatedAt: serverTimestamp(),
    },
    { merge: true },
  );
}
