import 'package:flutter_test/flutter_test.dart';
import 'package:guess_up/core/app_config.dart';
import 'package:guess_up/domain/models/deck.dart';
import 'package:guess_up/data/mappers/deck_mappers.dart';
import 'package:guess_up/data/cooldown/cooldown_store.dart';
import 'package:guess_up/data/game/session_word_tracker.dart';
import 'package:guess_up/services/deck_randomizer.dart';

void main() {
  group('Canonical Deck Model & Slug Tests', () {
    test('Validates canonical deck creation and slug generation', () {
      final slug = Deck.generateSlug('Bollywood Buffs 2026!');
      expect(slug, equals('bollywood-buffs-2026'));
      expect(Deck.isValidSlug(slug), isTrue);

      final invalidSlug = 'Bollywood_Buffs!';
      expect(Deck.isValidSlug(invalidSlug), isFalse);
    });

    test('Validates DeckGradient conversions and flutterColors', () {
      final gradient = DeckGradient(
        type: GradientType.linear,
        begin: 'topLeft',
        end: 'bottomRight',
        colors: const [0xFFFFD600, 0xFFFF8F00],
      );

      final flutterGrad = gradient.toFlutterGradient();
      expect(flutterGrad.colors.length, equals(2));
      expect(flutterGrad.colors.first.toARGB32(), equals(0xFFFFD600));
      expect(flutterGrad.colors.last.toARGB32(), equals(0xFFFF8F00));
    });

    test('Handles legacy ARGB hex color strings correctly', () {
      final color = DeckMapper.hexToArgb('#FFD600');
      expect(color, equals(0xFFFFD600));

      final hex = DeckMapper.argbToHex(0xFFFFD600);
      expect(hex, equals('#ffd600'));
    });
  });

  group('DeckMapper Firestore Boundary Tests', () {
    test('Parses legacy gradient List<dynamic> backwards-compatibly', () {
      final rawFirestore = {
        'id': 'cricket-fever',
        'name': 'Cricket Fever',
        'description': 'Cricket quiz',
        'icon': '🏏',
        'words': ['Sachin', 'Dhoni', 'Kohli'],
        'wordsCount': 3,
        'version': 1,
        'gradient': ['#FF6D00', '#DD2C00'],
      };

      final deck = DeckMapper.fromFirestore('cricket-fever', rawFirestore);
      expect(deck.id, equals('cricket-fever'));
      expect(deck.name, equals('Cricket Fever'));
      expect(deck.words.length, equals(3));
      expect(deck.gradient.colors.length, equals(2));
      expect(deck.gradient.colors[0], equals(0xFFFF6D00));
      expect(deck.gradient.colors[1], equals(0xFFDD2C00));
    });

    test('toFirestore never includes updatedAt and derives wordsCount from words.length', () {
      final deck = Deck(
        id: 'tech-giants',
        name: 'Tech Giants',
        description: 'Tech companies',
        icon: '💻',
        gradient: DeckGradient(colors: const [0xFF00E5FF, 0xFF0091EA]),
        isAvailable: true,
        isTrending: false,
        sortOrder: 1,
        words: const ['Google', 'Apple', 'Microsoft', 'Amazon'],
        version: 2,
      );

      final map = DeckMapper.toFirestore(deck);
      expect(map.containsKey('updatedAt'), isFalse,
          reason: 'updatedAt must be caller responsibility via serverTimestamp()');
      expect(map['wordsCount'], equals(4));
      expect(map['version'], equals(2));
    });
  });

  group('SessionWordTracker & CooldownStore Tests', () {
    test('SessionWordTracker records seen words and resets cleanly', () {
      final tracker = SessionWordTracker();
      expect(tracker.seenCount, equals(0));

      tracker.record('Shah Rukh Khan');
      tracker.record('Amitabh Bachchan');

      expect(tracker.contains('shah rukh khan'), isTrue);
      expect(tracker.contains('SHAH RUKH KHAN'), isTrue);
      expect(tracker.contains('Deepika Padukone'), isFalse);
      expect(tracker.seenCount, equals(2));

      tracker.reset();
      expect(tracker.seenCount, equals(0));
      expect(tracker.contains('shah rukh khan'), isFalse);
    });

    test('CooldownStore enforces FIFO cap of 50 normalized words per deck', () async {
      final store = CooldownStore();
      final deckId = 'test-deck';

      // Add 60 words
      final words = List.generate(60, (i) => 'Word $i');
      await store.appendSessionWords(deckId, words);

      final cooldownWords = await store.getDeckCooldown(deckId);
      expect(cooldownWords.length, equals(AppConfig.cooldownCapacityPerDeck)); // 50
      expect(cooldownWords.contains('word 0'), isFalse, reason: 'First 10 words evicted by FIFO');
      expect(cooldownWords.contains('word 59'), isTrue);
    });
  });

  group('DeckRandomizer Word Selection with Exhaustion Fallback', () {
    test('Excludes cooldown and session words, resets cooldown on exhaustion', () async {
      final deck = Deck(
        id: 'mini-deck',
        name: 'Mini Deck',
        description: 'Small deck for exhaustion test',
        icon: '🎯',
        gradient: DeckGradient(colors: const [0xFFFFEA00, 0xFFFF9100]),
        isAvailable: true,
        isTrending: false,
        sortOrder: 1,
        words: const ['Alpha', 'Beta', 'Gamma'],
        version: 1,
      );

      final tracker = SessionWordTracker();
      final cooldownStore = CooldownStore();

      // Put 'Alpha' and 'Beta' into cooldown
      await cooldownStore.appendSessionWords(deck.id, ['Alpha', 'Beta']);

      // 1. Shuffled words should give Gamma first (only available non-cooldown word)
      final shuffled1 = await DeckRandomizer.getShuffledWordsAsync(
        [deck],
        sessionTracker: tracker,
        cooldownStore: cooldownStore,
      );
      expect(shuffled1.first, equals('Gamma'));

      // 2. Simulate Gamma is played in session
      tracker.record('Gamma');

      // 3. Now all 3 are exhausted: Alpha and Beta in cooldown, Gamma in session.
      // Randomizer must reset cooldown and return Alpha and Beta, preserving session exclusion of Gamma.
      final shuffled2 = await DeckRandomizer.getShuffledWordsAsync(
        [deck],
        sessionTracker: tracker,
        cooldownStore: cooldownStore,
      );
      expect(shuffled2.contains('Gamma'), isFalse, reason: 'Session exclusion preserved');
      expect(shuffled2.toSet(), equals({'Alpha', 'Beta'}));
    });
  });
}
