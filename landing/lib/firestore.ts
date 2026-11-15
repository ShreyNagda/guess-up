import {
  collection,
  getDocs,
  doc,
  setDoc,
  deleteDoc,
  serverTimestamp,
} from "firebase/firestore";
import { getDb } from "./firebase";

export interface Deck {
  id?: string;
  name: string;
  description: string;
  icon: string;
  isAvailable: boolean;
  isTrending: boolean;
  sortOrder: number;
  words: string[];
  wordsCount: number;
  gradient?: string[];
  updatedAt?: any;

  // Compatibility aliases
  title?: string;
  cards?: string[];
  desc?: string;
}

export async function getDecksFromFirestore(): Promise<Deck[]> {
  try {
    const db = getDb();
    let snapshot;
    try {
      snapshot = await getDocs(collection(db, "categories"));
    } catch (e) {
      snapshot = await getDocs(collection(db, "decks"));
    }

    if (snapshot.empty) {
      try {
        const fallbackSnap = await getDocs(collection(db, "decks"));
        if (!fallbackSnap.empty) {
          snapshot = fallbackSnap;
        }
      } catch (e) {}
    }

    const mapped = snapshot.docs.map((docSnap) => {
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

      const gradientList =
        Array.isArray(data.gradient) && data.gradient.length > 0
          ? data.gradient
              .map((c: any) => String(c).trim())
              .filter((c: string) => c.length > 0)
              .slice(0, 3)
          : undefined;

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
        gradient: gradientList,
        isAvailable:
          data.isAvailable !== undefined ? Boolean(data.isAvailable) : true,
        isTrending: Boolean(data.isTrending),
        sortOrder: Number(data.sortOrder || 0),
        updatedAt: data.updatedAt,
      };
    });

    return mapped.sort((a, b) => {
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

export function generateSlug(name: string): string {
  return (
    name
      .toLowerCase()
      .trim()
      .replace(/[^a-z0-9]+/g, "-")
      .replace(/^-+|-+$/g, "") || "unnamed-deck"
  );
}

export async function createDeckInFirestore(
  deck: Omit<Deck, "id">,
): Promise<Deck> {
  const db = getDb();
  const nameVal = (deck.name || deck.title || "Untitled Deck").trim();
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

  const cleanGradient = Array.isArray(deck.gradient)
    ? deck.gradient
        .map((c) => String(c).trim())
        .filter((c) => c.length > 0)
        .slice(0, 3)
    : undefined;

  const docId = generateSlug(nameVal);

  const payload: Record<string, any> = {
    name: nameVal,
    description: descVal,
    icon: iconVal,
    isAvailable: deck.isAvailable !== false,
    isTrending: Boolean(deck.isTrending),
    sortOrder: Number(deck.sortOrder || 0),
    words: cleanWords,
    wordsCount: cleanWords.length,
    updatedAt: serverTimestamp(),
  };
  if (cleanGradient && cleanGradient.length > 0) {
    payload.gradient = cleanGradient;
  }

  await setDoc(doc(db, "categories", docId), payload);
  return {
    id: docId,
    name: nameVal,
    title: nameVal,
    icon: iconVal,
    description: descVal,
    desc: descVal,
    words: cleanWords,
    cards: cleanWords,
    wordsCount: cleanWords.length,
    gradient: cleanGradient,
    isAvailable: deck.isAvailable !== false,
    isTrending: Boolean(deck.isTrending),
    sortOrder: Number(deck.sortOrder || 0),
  };
}

export async function updateDeckInFirestore(
  id: string,
  deck: Omit<Deck, "id">,
): Promise<void> {
  const db = getDb();
  const nameVal = (deck.name || deck.title || "Untitled Deck").trim();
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

  const cleanGradient = Array.isArray(deck.gradient)
    ? deck.gradient
        .map((c) => String(c).trim())
        .filter((c) => c.length > 0)
        .slice(0, 3)
    : undefined;

  const payload: Record<string, any> = {
    name: nameVal,
    description: descVal,
    icon: iconVal,
    isAvailable: deck.isAvailable !== false,
    isTrending: Boolean(deck.isTrending),
    sortOrder: Number(deck.sortOrder || 0),
    words: cleanWords,
    wordsCount: cleanWords.length,
    updatedAt: serverTimestamp(),
  };
  if (cleanGradient && cleanGradient.length > 0) {
    payload.gradient = cleanGradient;
  }

  try {
    const categoryRef = doc(db, "categories", id);
    await setDoc(categoryRef, payload);
  } catch (e) {
    const deckRef = doc(db, "decks", id);
    await setDoc(deckRef, payload);
  }
}

export async function updateDeckSortOrder(
  id: string,
  sortOrder: number,
): Promise<void> {
  const db = getDb();
  const updateData = {
    sortOrder,
    updatedAt: serverTimestamp(),
  };
  try {
    const categoryRef = doc(db, "categories", id);
    await setDoc(categoryRef, updateData, { merge: true });
  } catch (e) {
    const deckRef = doc(db, "decks", id);
    await setDoc(deckRef, updateData, { merge: true });
  }
}

export async function updateDecksOrder(
  orderedDecks: { id: string; sortOrder: number }[],
): Promise<void> {
  await Promise.all(
    orderedDecks.map((item) => updateDeckSortOrder(item.id, item.sortOrder)),
  );
}

export async function deleteDeckFromFirestore(id: string): Promise<void> {
  const db = getDb();
  try {
    await deleteDoc(doc(db, "categories", id));
  } catch (e) {
    await deleteDoc(doc(db, "decks", id));
  }
}
