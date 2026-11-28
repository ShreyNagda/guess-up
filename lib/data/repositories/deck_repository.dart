import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:guess_up/data/cooldown/cooldown_store.dart';
import 'package:guess_up/data/local/hive/deck_hive.dart';
import 'package:guess_up/data/local/hive/hive_boxes.dart';
import 'package:guess_up/data/mappers/deck_mappers.dart';
import 'package:guess_up/domain/models/deck.dart';
import 'package:hive_flutter/hive_flutter.dart';

/// Single Source of Truth for deck fetching & caching.
///
/// Architecture Pipeline:
/// 1. Check internet connection.
/// 2. If online:
///    - Fetch decks from Firebase Firestore.
///    - Populate Hive box with the Firestore decks.
///    - Return decks from Hive box.
/// 3. If offline / fetch failed:
///    - Check Hive box (for previously cached Firestore decks or custom decks).
///    - If Hive has decks -> return Hive decks.
///    - If Hive is empty -> fetch directly from assets/data/data.json in memory
///      (WITHOUT populating Hive box).
class DeckRepository {
  static const String _assetJsonPath = 'assets/data/data.json';
  static const String _assetJsonFallback = 'assets/data.json';

  final FirebaseFirestore _firestore;
  final CooldownStore _cooldownStore;
  final Connectivity _connectivity;

  Box<DeckHive>? _decksBox;
  Box<dynamic>? _appMetaBox;

  List<Deck>? _inMemoryJsonFallbackDecks;

  DeckRepository({
    FirebaseFirestore? firestore,
    CooldownStore? cooldownStore,
    Connectivity? connectivity,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _cooldownStore = cooldownStore ?? CooldownStore(),
        _connectivity = connectivity ?? Connectivity();

  Future<void> _initBoxes() async {
    _decksBox ??= await Hive.openBox<DeckHive>(HiveBoxes.decks);
    _appMetaBox ??= await Hive.openBox<dynamic>(HiveBoxes.appMeta);
    await _cooldownStore.init();
  }

  /// The primary pipeline:
  /// Check internet connection -> Check Hive box -> Use JSON file
  Future<List<Deck>> loadDecks({bool forceRefresh = false}) async {
    await _initBoxes();

    final isOnline = await hasInternetConnection();

    // 1. Check internet connection
    if (isOnline) {
      try {
        final synced = await syncFromFirestore();
        if (synced) {
          final decks = getDecksFromHive();
          if (decks.isNotEmpty) {
            return decks;
          }
        }
      } catch (e) {
        debugPrint('[DeckRepository] Online Firestore fetch notice: $e');
      }
    }

    // 2. Check Hive box (saved from earlier online syncs or user custom decks)
    final hiveDecks = getDecksFromHive();
    if (hiveDecks.isNotEmpty) {
      return hiveDecks;
    }

    // 3. Use JSON file directly in memory (only called when offline & Hive is empty)
    return await loadBundledJsonDecks();
  }

  /// Syncs decks from Firestore into Hive.
  /// Hive box is ONLY populated if there is an internet connection and data is fetched from Firestore.
  Future<bool> syncFromFirestore() async {
    await _initBoxes();

    try {
      final manifestDoc =
          await _firestore.collection('metadata').doc('deck_versions').get();

      if (manifestDoc.exists) {
        final data = manifestDoc.data() ?? {};
        final versions = (data['versions'] as Map?)?.cast<String, dynamic>() ?? {};

        for (final entry in versions.entries) {
          final deckId = entry.key;
          final remoteVersion = _extractVersion(entry.value);
          final localVersion = _decksBox!.get(deckId)?.version ?? 0;

          if (remoteVersion != null && remoteVersion > localVersion) {
            await _downloadDeck(deckId);
          }
        }
      } else {
        // Fetch all documents directly from 'decks' collection
        final snapshot = await _firestore.collection('decks').get();
        if (snapshot.docs.isNotEmpty) {
          for (final doc in snapshot.docs) {
            final deckId = doc.id;
            final data = doc.data();
            final mapped = DeckMapper.fromFirestore(deckId, data)
                .copyWith(lastSyncedAt: DateTime.now());
            await _decksBox!.put(deckId, DeckMapper.toHive(mapped));
          }
        }
      }

      await _appMetaBox!.put(
        AppMetaKeys.lastFullCheckMs,
        DateTime.now().millisecondsSinceEpoch,
      );
      return true;
    } catch (e) {
      debugPrint('[DeckRepository] Firestore sync error: $e');
      return false;
    }
  }

  Future<void> _downloadDeck(String deckId) async {
    try {
      final doc = await _firestore.collection('decks').doc(deckId).get();
      if (!doc.exists) return;
      final data = doc.data();
      if (data == null) return;

      final mapped = DeckMapper.fromFirestore(deckId, data)
          .copyWith(lastSyncedAt: DateTime.now());
      await _decksBox!.put(deckId, DeckMapper.toHive(mapped));
      await _cooldownStore.clearDeckCooldown(deckId);
    } catch (e) {
      debugPrint('[DeckRepository] Download error for deck $deckId: $e');
    }
  }

  /// Gets all available decks currently stored in Hive.
  List<Deck> getDecksFromHive() {
    if (_decksBox == null || !_decksBox!.isOpen) return [];
    return _decksBox!.values
        .where((hive) => hive.isAvailable)
        .map((hive) => DeckMapper.fromHive(hive))
        .toList();
  }

  /// Directly parses assets/data/data.json in memory without touching Hive.
  Future<List<Deck>> loadBundledJsonDecks() async {
    if (_inMemoryJsonFallbackDecks != null &&
        _inMemoryJsonFallbackDecks!.isNotEmpty) {
      return _inMemoryJsonFallbackDecks!;
    }

    try {
      String raw;
      try {
        raw = await rootBundle.loadString(_assetJsonPath);
      } catch (_) {
        raw = await rootBundle.loadString(_assetJsonFallback);
      }

      final decoded = jsonDecode(raw);
      if (decoded is! Map) return [];

      final decksRaw = (decoded['decks'] as List?) ?? [];
      final List<Deck> decks = [];

      for (final item in decksRaw) {
        if (item is! Map) continue;
        final map = item.cast<String, dynamic>();
        final id = (map['id']?.toString() ?? '').trim();
        if (id.isEmpty) continue;

        decks.add(DeckMapper.fromFirestore(id, map));
      }

      _inMemoryJsonFallbackDecks = decks;
      debugPrint(
        '[DeckRepository] Loaded ${decks.length} bundled fallback decks directly from JSON (Hive untouched).',
      );
      return decks;
    } catch (e) {
      debugPrint('[DeckRepository] Error parsing bundled JSON file: $e');
      return [];
    }
  }

  Future<bool> hasInternetConnection() async {
    try {
      final connectivity = await _connectivity.checkConnectivity();
      return !connectivity.contains(ConnectivityResult.none);
    } catch (_) {
      return false;
    }
  }

  int? _extractVersion(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is Map) return _extractVersion(value['version']);
    return int.tryParse(value?.toString() ?? '');
  }
}
