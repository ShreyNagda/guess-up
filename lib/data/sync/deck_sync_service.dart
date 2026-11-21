import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:guess_up/core/app_config.dart';
import 'package:guess_up/data/bootstrap/deck_asset_bootstrap.dart';
import 'package:guess_up/data/cooldown/cooldown_store.dart';
import 'package:guess_up/data/local/hive/deck_hive.dart';
import 'package:guess_up/data/local/hive/hive_boxes.dart';
import 'package:guess_up/data/mappers/deck_mappers.dart';
import 'package:guess_up/data/migration/deck_hive_migration.dart';
import 'package:hive_flutter/hive_flutter.dart';

class SyncResult {
  final bool skipped;
  final bool manifestRead;
  final int decksUpdated;
  final int decksAdded;
  final String? error;

  const SyncResult({
    required this.skipped,
    required this.manifestRead,
    required this.decksUpdated,
    required this.decksAdded,
    this.error,
  });
}

class DeckSyncService {
  DeckSyncService({
    FirebaseFirestore? firestore,
    CooldownStore? cooldownStore,
    DeckAssetBootstrap? bootstrap,
    DeckHiveMigration? migration,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _cooldownStore = cooldownStore ?? CooldownStore(),
       _bootstrap = bootstrap ?? DeckAssetBootstrap(),
       _migration = migration ?? DeckHiveMigration();

  final FirebaseFirestore _firestore;
  final CooldownStore _cooldownStore;
  final DeckAssetBootstrap _bootstrap;
  final DeckHiveMigration _migration;

  Box<DeckHive>? _decksBox;
  Box<dynamic>? _appMetaBox;

  Duration get checkInterval => Duration(hours: AppConfig.syncIntervalHours);

  Future<void> bootstrap({bool forceAsset = false}) async {
    _decksBox ??= await Hive.openBox<DeckHive>(HiveBoxes.decks);
    _appMetaBox ??= await Hive.openBox<dynamic>(HiveBoxes.appMeta);
    await _cooldownStore.init();
    await _bootstrap.seedIfEmpty(force: forceAsset);
    await _migration.migrateIfNeeded();
  }

  Future<void> maybeScheduledCheck() async {
    await checkForUpdates(force: false);
  }

  Future<SyncResult> checkForUpdates({bool force = false}) async {
    await bootstrap(forceAsset: force);

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final lastAttempt =
        (_appMetaBox!.get(AppMetaKeys.lastFullCheckAttemptMs) as int?) ?? 0;

    if (!force && nowMs - lastAttempt < checkInterval.inMilliseconds) {
      return const SyncResult(
        skipped: true,
        manifestRead: false,
        decksUpdated: 0,
        decksAdded: 0,
      );
    }

    await _appMetaBox!.put(AppMetaKeys.lastFullCheckAttemptMs, nowMs);

    if (!await _hasInternetConnection()) {
      return const SyncResult(
        skipped: true,
        manifestRead: false,
        decksUpdated: 0,
        decksAdded: 0,
      );
    }

    try {
      final manifest =
          await _firestore.collection('metadata').doc('deck_versions').get();

      await _appMetaBox!.put(AppMetaKeys.lastFullCheckMs, nowMs);

      if (!manifest.exists) {
        return const SyncResult(
          skipped: true,
          manifestRead: true,
          decksUpdated: 0,
          decksAdded: 0,
        );
      }

      final data = manifest.data() ?? <String, dynamic>{};
      final versions =
          (data['versions'] as Map?)?.cast<String, dynamic>() ??
          <String, dynamic>{};

      int updated = 0;
      int added = 0;

      for (final entry in versions.entries) {
        final deckId = entry.key;
        final remoteVersion = _extractRemoteVersion(entry.value);
        if (remoteVersion == null) {
          continue;
        }

        final localVersion = _decksBox!.get(deckId)?.version ?? 0;
        if (remoteVersion > localVersion) {
          final existed = _decksBox!.containsKey(deckId);
          final changed = await downloadDeck(deckId, remoteVersion);
          if (changed) {
            if (existed) {
              updated++;
            } else {
              added++;
            }
          }
        }
      }

      return SyncResult(
        skipped: false,
        manifestRead: true,
        decksUpdated: updated,
        decksAdded: added,
      );
    } catch (e) {
      return SyncResult(
        skipped: true,
        manifestRead: false,
        decksUpdated: 0,
        decksAdded: 0,
        error: e.toString(),
      );
    }
  }

  Future<bool> downloadDeck(String deckId, int expectedRemoteVersion) async {
    await bootstrap();

    try {
      final doc = await _firestore.collection('decks').doc(deckId).get();
      if (!doc.exists) {
        return false;
      }

      final data = doc.data();
      if (data == null) {
        return false;
      }

      final remoteVersion = (data['version'] as num?)?.toInt();
      if (remoteVersion == null || remoteVersion != expectedRemoteVersion) {
        return false;
      }

      final mapped = DeckMapper.fromFirestore(
        deckId,
        data,
      ).copyWith(lastSyncedAt: DateTime.now());
      final hiveDeck = DeckMapper.toHive(mapped);
      await _decksBox!.put(deckId, hiveDeck);

      // Per sync contract: higher remote version invalidates local cooldown.
      await _cooldownStore.clearDeckCooldown(deckId);
      return true;
    } catch (_) {
      // Swallow sync errors to keep the app playable offline.
      return false;
    }
  }

  Future<bool> _hasInternetConnection() async {
    try {
      final connectivity = await Connectivity().checkConnectivity();
      return !connectivity.contains(ConnectivityResult.none);
    } catch (_) {
      return false;
    }
  }

  int? _extractRemoteVersion(dynamic payload) {
    if (payload is Map<String, dynamic>) {
      final value = payload['version'];
      if (value is int) return value;
      if (value is num) return value.toInt();
      return int.tryParse(value?.toString() ?? '');
    }
    if (payload is Map) {
      final value = payload['version'];
      if (value is int) return value;
      if (value is num) return value.toInt();
      return int.tryParse(value?.toString() ?? '');
    }
    return null;
  }
}
