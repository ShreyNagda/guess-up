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

  Box<DeckHive>? _decksBox;
  Box<dynamic>? _appMetaBox;
  Box<dynamic>? _cooldownsBox;

  Future<void> _initBoxes() async {
    _decksBox ??= await Hive.openBox<DeckHive>(HiveBoxes.decks);
    _appMetaBox ??= await Hive.openBox<dynamic>(HiveBoxes.appMeta);
    _cooldownsBox ??= await Hive.openBox<dynamic>(HiveBoxes.cooldowns);
  }

  Future<void> seedIfEmpty() async {
    await _initBoxes();

    if (_decksBox!.isNotEmpty) {
      return;
    }

    final raw = await rootBundle.loadString(_assetPath);
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final schemaVersion =
        (decoded['schemaVersion'] as num?)?.toInt() ??
        AppConfig.hiveSchemaVersion;
    final decksRaw = (decoded['decks'] as List?) ?? <dynamic>[];

    for (final item in decksRaw) {
      if (item is! Map<String, dynamic>) {
        continue;
      }

      final id = (item['id']?.toString() ?? '').trim();
      if (id.isEmpty) {
        continue;
      }

      Deck.validateDeckId(id);

      final deck = DeckMapper.fromFirestore(id, item).copyWith(
        version: (item['version'] as num?)?.toInt() ?? 1,
        updatedAt: null,
        lastSyncedAt: null,
      );

      await _decksBox!.put(id, DeckMapper.toHive(deck));
    }

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    await _appMetaBox!.put(AppMetaKeys.bundledSeededMs, nowMs);
    await _appMetaBox!.put(AppMetaKeys.bundledSchemaVersion, schemaVersion);
  }

  Future<void> reseedFromAsset() async {
    if (!kDebugMode) {
      throw StateError('reseedFromAsset is debug-only.');
    }

    await _initBoxes();

    await _decksBox!.clear();
    await _cooldownsBox!.clear();
    await _appMetaBox!.delete(AppMetaKeys.lastFullCheckMs);

    await seedIfEmpty();
  }
}
