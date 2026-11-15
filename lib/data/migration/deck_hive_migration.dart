import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:guess_up/core/app_config.dart';
import 'package:guess_up/data/local/hive/deck_hive.dart';
import 'package:guess_up/data/local/hive/hive_boxes.dart';
import 'package:guess_up/data/mappers/deck_mappers.dart';
import 'package:guess_up/domain/models/deck.dart';
import 'package:guess_up/data/migration/legacy_category_entity.dart';
import 'package:hive_flutter/hive_flutter.dart';

class DeckHiveMigration {
  static const String _legacyCategoriesCacheBox = 'categories_cache_box';
  static const String _legacyCustomDecksBox = 'custom_decks_box';
  static const String _legacyStorageKey = 'categories_device_storage';
  static const String _legacyStorageKeyFallback = 'categories_cache';

  Box<dynamic>? _appMetaBox;
  Box<DeckHive>? _decksBox;

  Future<void> _initBoxes() async {
    _appMetaBox ??= await Hive.openBox<dynamic>(HiveBoxes.appMeta);
    _decksBox ??= await Hive.openBox<DeckHive>(HiveBoxes.decks);
  }

  Future<void> migrateIfNeeded() async {
    await _initBoxes();

    final schemaVersion =
        (_appMetaBox!.get(AppMetaKeys.schemaVersion) as int?) ?? 0;

    if (schemaVersion >= AppConfig.hiveSchemaVersion) {
      await _cleanupLegacyBoxesIfNeeded();
      return;
    }

    try {
      final usedIds = _decksBox!.keys.map((e) => e.toString()).toSet();

      await _migrateLegacyCategoriesCache(usedIds);
      await _migrateLegacyCustomDecks(usedIds);

      final nowMs = DateTime.now().millisecondsSinceEpoch;
      await _appMetaBox!.put(
        AppMetaKeys.schemaVersion,
        AppConfig.hiveSchemaVersion,
      );
      await _appMetaBox!.put(AppMetaKeys.migratedAtMs, nowMs);
      await _appMetaBox!.put(AppMetaKeys.migratedBoxCleaned, false);
      await _appMetaBox!.delete(AppMetaKeys.migrationError);
    } catch (e) {
      debugPrint('Deck hive migration failed: $e');
      await _appMetaBox!.put(AppMetaKeys.migrationError, e.toString());
      // Per migration contract, do not advance schema version on failure.
    }
  }

  Future<void> _migrateLegacyCategoriesCache(Set<String> usedIds) async {
    if (!await Hive.boxExists(_legacyCategoriesCacheBox)) {
      return;
    }

    final legacyBox = await Hive.openBox<dynamic>(_legacyCategoriesCacheBox);
    final storedJson =
        (legacyBox.get(_legacyStorageKey) ??
                legacyBox.get(_legacyStorageKeyFallback))
            ?.toString();

    if (storedJson == null || storedJson.trim().isEmpty) {
      return;
    }

    final decoded = jsonDecode(storedJson);
    if (decoded is! List) {
      return;
    }

    for (final item in decoded) {
      if (item is! Map) {
        continue;
      }

      final data = item.cast<String, dynamic>();
      final deck = _mapLegacyDataToDeck(data, usedIds);
      if (deck == null) {
        continue;
      }

      await _decksBox!.put(deck.id, DeckMapper.toHive(deck));
    }
  }

  Future<void> _migrateLegacyCustomDecks(Set<String> usedIds) async {
    if (!await Hive.boxExists(_legacyCustomDecksBox)) {
      return;
    }

    if (!Hive.isAdapterRegistered(1)) {
      Hive.registerAdapter(CategoryEntityAdapter());
    }

    final box = await Hive.openBox<CategoryEntity>(_legacyCustomDecksBox);
    for (final entity in box.values) {
      final rawId = entity.id.trim();
      final fallbackName = entity.name.trim();

      final normalizedId = _makeUniqueDeckId(
        rawId.isNotEmpty ? rawId : Deck.slugify(fallbackName),
        usedIds,
      );
      if (normalizedId == null) {
        continue;
      }

      final words = Deck.normalizeWords(entity.words);
      final gradientFallback = <String>[
        if ((entity.color ?? '').trim().isNotEmpty) (entity.color ?? '').trim(),
        if ((entity.gradientEnd ?? '').trim().isNotEmpty)
          (entity.gradientEnd ?? '').trim(),
      ];
      final legacyMap = <String, dynamic>{
        'name': entity.name,
        'description': entity.description ?? '',
        'icon': entity.icon,
        'gradient': entity.gradient ?? gradientFallback,
        'isAvailable': entity.isAvailable,
        'isTrending': entity.isTrending,
        'sortOrder': entity.sortOrder,
        'words': words,
        'version': 1,
      };

      final migrated = DeckMapper.fromFirestore(
        normalizedId,
        legacyMap,
      ).copyWith(version: 1, updatedAt: null, lastSyncedAt: null);

      await _decksBox!.put(migrated.id, DeckMapper.toHive(migrated));
    }
  }

  Deck? _mapLegacyDataToDeck(Map<String, dynamic> data, Set<String> usedIds) {
    final name = (data['name'] ?? data['title'] ?? '').toString().trim();
    final rawId = (data['id'] ?? '').toString().trim();
    final normalizedId = _makeUniqueDeckId(
      rawId.isNotEmpty ? rawId : Deck.slugify(name),
      usedIds,
    );

    if (normalizedId == null) {
      return null;
    }

    final dynamic rawWords = data['words'] ?? data['cards'];
    final words =
        rawWords is List
            ? Deck.normalizeWords(rawWords.map((e) => e.toString()).toList())
            : <String>[];

    final legacyMap = <String, dynamic>{
      'name': name,
      'description': (data['description'] ?? data['desc'] ?? '').toString(),
      'icon': (data['icon'] ?? '🎮').toString(),
      'gradient': data['gradient'],
      'isAvailable': data['isAvailable'] ?? true,
      'isTrending': data['isTrending'] == true,
      'sortOrder': data['sortOrder'] ?? 0,
      'words': words,
      'version': 1,
    };

    return DeckMapper.fromFirestore(
      normalizedId,
      legacyMap,
    ).copyWith(version: 1, updatedAt: null, lastSyncedAt: null);
  }

  String? _makeUniqueDeckId(String candidate, Set<String> usedIds) {
    final normalized = Deck.slugify(candidate);
    if (normalized.isEmpty) {
      return null;
    }

    var id = normalized;
    var suffix = 2;
    while (usedIds.contains(id)) {
      id = '$normalized-$suffix';
      suffix++;
    }

    if (!Deck.deckIdPattern.hasMatch(id)) {
      return null;
    }

    usedIds.add(id);
    return id;
  }

  Future<void> _cleanupLegacyBoxesIfNeeded() async {
    final migratedCleaned =
        (_appMetaBox!.get(AppMetaKeys.migratedBoxCleaned) as bool?) ?? false;

    if (migratedCleaned) {
      return;
    }

    if (await Hive.boxExists(_legacyCategoriesCacheBox)) {
      await Hive.deleteBoxFromDisk(_legacyCategoriesCacheBox);
    }

    await _appMetaBox!.put(AppMetaKeys.migratedBoxCleaned, true);
  }
}
