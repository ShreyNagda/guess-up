import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:guess_up/core/app_config.dart';
import 'package:guess_up/data/local/hive/deck_hive.dart';
import 'package:guess_up/data/local/hive/hive_boxes.dart';
import 'package:guess_up/data/mappers/deck_mappers.dart';
import 'package:guess_up/domain/models/deck.dart';
import 'package:hive_flutter/hive_flutter.dart';

class DeckAssetBootstrap {
  static const String _assetPath = 'assets/data/data.json';
  static const String _assetPathFallback = 'assets/data.json';
  static const String _bundledDataVersionKey = 'bundled_data_v3_reseeded';

  Box<DeckHive>? _decksBox;
  Box<dynamic>? _appMetaBox;
  Box<dynamic>? _cooldownsBox;

  Future<void> _initBoxes() async {
    _decksBox ??= await Hive.openBox<DeckHive>(HiveBoxes.decks);
    _appMetaBox ??= await Hive.openBox<dynamic>(HiveBoxes.appMeta);
    _cooldownsBox ??= await Hive.openBox<dynamic>(HiveBoxes.cooldowns);
  }

  Future<void> seedIfEmpty({bool force = false}) async {
    await _initBoxes();

    final hasSeeded = _appMetaBox!.get(_bundledDataVersionKey) == true;

    // If box already has decks and data.json v3 has been seeded, skip unless forced
    if (_decksBox!.isNotEmpty && hasSeeded && !force) {
      return;
    }

    // Preserve user custom decks, but remove old bundled data to ensure fresh seed
    final customDecks =
        _decksBox!.values.where((d) => d.id.startsWith('custom')).toList();

    await _decksBox!.clear();

    for (final custom in customDecks) {
      await _decksBox!.put(custom.id, custom);
    }

    await seedFromAsset();
  }

  Future<void> forceReseed() async {
    await seedIfEmpty(force: true);
  }

  Future<void> seedFromAsset() async {
    await _initBoxes();

    try {
      String raw;
      try {
        raw = await rootBundle.loadString(_assetPath);
      } catch (_) {
        raw = await rootBundle.loadString(_assetPathFallback);
      }

      final decoded = jsonDecode(raw);
      if (decoded is! Map) {
        debugPrint('[DeckAssetBootstrap] Invalid root element in $_assetPath');
        return;
      }

      final rootMap = decoded.cast<String, dynamic>();
      final schemaVersion =
          (rootMap['schemaVersion'] as num?)?.toInt() ??
          AppConfig.hiveSchemaVersion;
      final decksRaw = (rootMap['decks'] as List?) ?? <dynamic>[];

      int count = 0;
      for (final item in decksRaw) {
        if (item is! Map) {
          continue;
        }

        final deckMap = item.cast<String, dynamic>();
        final id = (deckMap['id']?.toString() ?? '').trim();
        if (id.isEmpty) {
          continue;
        }

        Deck.validateDeckId(id);

        final deck = DeckMapper.fromFirestore(id, deckMap).copyWith(
          version: (deckMap['version'] as num?)?.toInt() ?? 1,
          updatedAt: null,
          lastSyncedAt: null,
        );

        await _decksBox!.put(id, DeckMapper.toHive(deck));
        count++;
      }

      final nowMs = DateTime.now().millisecondsSinceEpoch;
      await _appMetaBox!.put(_bundledDataVersionKey, true);
      await _appMetaBox!.put(AppMetaKeys.bundledSeededMs, nowMs);
      await _appMetaBox!.put(AppMetaKeys.bundledSchemaVersion, schemaVersion);
      debugPrint(
        '[DeckAssetBootstrap] Successfully populated $count decks into Hive box from $_assetPath',
      );
    } catch (e, st) {
      debugPrint(
        '[DeckAssetBootstrap] Error populating from $_assetPath: $e\n$st',
      );
    }
  }

  Future<void> reseedFromAsset() async {
    if (!kDebugMode) {
      throw StateError('reseedFromAsset is debug-only.');
    }

    await _initBoxes();

    await _decksBox!.clear();
    await _cooldownsBox!.clear();
    await _appMetaBox!.delete(AppMetaKeys.lastFullCheckMs);
    await _appMetaBox!.delete(_bundledDataVersionKey);

    await seedFromAsset();
  }
}
