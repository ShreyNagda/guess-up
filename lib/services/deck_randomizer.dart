import 'dart:math';
import 'package:guess_up/data/cooldown/cooldown_store.dart';
import 'package:guess_up/data/game/session_word_tracker.dart';
import 'package:guess_up/domain/models/deck.dart';
import 'package:guess_up/services/storage_service.dart';

class DeckRandomizer {
  static final Random _random = Random();

  /// Clears the in-memory shuffled word pool cache
  static void clearWordPoolCache() {}

  /// Async shuffled word generator respecting CooldownStore (50 FIFO) and SessionWordTracker
  static Future<List<String>> getShuffledWordsAsync(
    List<Deck> selectedDecks, {
    SessionWordTracker? sessionTracker,
    CooldownStore? cooldownStore,
  }) async {
    if (selectedDecks.isEmpty) return [];

    final cooldown = cooldownStore ?? CooldownStore();
    await cooldown.init();

    final Map<String, List<String>> deckWordPools = {};
    int maxDeckWordCount = 0;

    for (final deck in selectedDecks) {
      final deckCooldown = await cooldown.getDeckCooldown(deck.id);

      // 1. Exclude session + cooldown
      List<String> unplayed = deck.words.where((w) {
        final norm = CooldownStore().normalizeWord(w);
        final inSession = sessionTracker?.contains(w) ?? false;
        final inCooldown = deckCooldown.contains(norm);
        return !inSession && !inCooldown;
      }).toList();

      // 2. Per Step 40: If exhausted, reset deck cooldown once and retry while preserving session set
      if (unplayed.isEmpty) {
        await cooldown.clearDeckCooldown(deck.id);
        unplayed = deck.words.where((w) {
          final inSession = sessionTracker?.contains(w) ?? false;
          return !inSession;
        }).toList();
      }

      // 3. Fallback: if session also exhausts all words, use all normalized deck words
      final wordsToUse = unplayed.isNotEmpty ? unplayed : deck.words;

      if (wordsToUse.isNotEmpty) {
        final shuffled = List<String>.from(wordsToUse)..shuffle(_random);
        deckWordPools[deck.id] = shuffled;
        if (shuffled.length > maxDeckWordCount) {
          maxDeckWordCount = shuffled.length;
        }
      }
    }

    if (deckWordPools.isEmpty) return [];

    // Single Deck
    if (deckWordPools.length == 1) {
      final words = deckWordPools.values.first.toSet().toList();
      return words;
    }

    // Multi-Deck: Round-Robin Interleaving with Localized Jitter
    final List<String> interleavedResult = [];
    final Set<String> seenWords = {};

    for (int step = 0; step < maxDeckWordCount; step++) {
      final deckIds = deckWordPools.keys.toList()..shuffle(_random);
      for (final deckId in deckIds) {
        final pool = deckWordPools[deckId]!;
        if (step < pool.length) {
          final word = pool[step].trim();
          final norm = CooldownStore().normalizeWord(word);
          if (word.isNotEmpty && !seenWords.contains(norm)) {
            seenWords.add(norm);
            interleavedResult.add(word);
          }
        }
      }
    }

    // Localized jitter swap (window = 3)
    for (int i = 0; i < interleavedResult.length - 1; i++) {
      int j = i + _random.nextInt(min(3, interleavedResult.length - i));
      if (i != j) {
        final temp = interleavedResult[i];
        interleavedResult[i] = interleavedResult[j];
        interleavedResult[j] = temp;
      }
    }

    return interleavedResult;
  }

  /// Synchronous fallback word generator
  static List<String> getShuffledWords(List<Deck> selectedDecks) {
    if (selectedDecks.isEmpty) return [];

    if (selectedDecks.length == 1) {
      final words = List<String>.from(selectedDecks.first.words);
      words.shuffle(_random);
      return words.toSet().toList();
    }

    final Map<String, List<String>> deckWordPools = {};
    int maxDeckWordCount = 0;

    for (final deck in selectedDecks) {
      if (deck.words.isNotEmpty) {
        final shuffled = List<String>.from(deck.words)..shuffle(_random);
        deckWordPools[deck.id] = shuffled;
        if (shuffled.length > maxDeckWordCount) {
          maxDeckWordCount = shuffled.length;
        }
      }
    }

    final List<String> interleavedResult = [];
    final Set<String> seenWords = {};

    for (int step = 0; step < maxDeckWordCount; step++) {
      final deckIds = deckWordPools.keys.toList()..shuffle(_random);
      for (final deckId in deckIds) {
        final pool = deckWordPools[deckId]!;
        if (step < pool.length) {
          final word = pool[step].trim();
          if (word.isNotEmpty && !seenWords.contains(word)) {
            seenWords.add(word);
            interleavedResult.add(word);
          }
        }
      }
    }

    for (int i = 0; i < interleavedResult.length - 1; i++) {
      int j = i + _random.nextInt(min(3, interleavedResult.length - i));
      if (i != j) {
        final temp = interleavedResult[i];
        interleavedResult[i] = interleavedResult[j];
        interleavedResult[j] = temp;
      }
    }

    return interleavedResult;
  }

  /// Picks a weighted random deck that excludes decks played in the last 2 games.
  static Deck pickWeightedRandomDeck(List<Deck> availableDecks) {
    if (availableDecks.isEmpty) {
      throw ArgumentError("availableDecks cannot be empty");
    }
    if (availableDecks.length == 1) return availableDecks.first;

    final recentHistory = GameStorageService().getRecentDeckHistory();

    List<Deck> candidates =
        availableDecks.where((d) => !recentHistory.contains(d.id)).toList();

    if (candidates.isEmpty && recentHistory.isNotEmpty) {
      final lastPlayedId = recentHistory.first;
      candidates = availableDecks.where((d) => d.id != lastPlayedId).toList();
    }

    if (candidates.isEmpty) {
      candidates = List.from(availableDecks);
    }

    candidates.shuffle(_random);
    return candidates.first;
  }
}
