import 'package:guess_up/core/app_config.dart';
import 'package:guess_up/data/local/hive/hive_boxes.dart';
import 'package:hive_flutter/hive_flutter.dart';

class CooldownStore {
  Box<dynamic>? _cooldownBox;
  final Map<String, List<String>> _inMemoryFallback = {};

  Future<void> init() async {
    try {
      if (Hive.isBoxOpen(HiveBoxes.cooldowns)) {
        _cooldownBox = Hive.box<dynamic>(HiveBoxes.cooldowns);
      } else {
        _cooldownBox = await Hive.openBox<dynamic>(HiveBoxes.cooldowns);
      }
    } catch (_) {
      // In-memory fallback if Hive is uninitialized (e.g. unit tests)
      _cooldownBox = null;
    }
  }

  String normalizeWord(String word) {
    return word.toLowerCase().trim().replaceAll(RegExp(r'\s+'), ' ');
  }

  Future<List<String>> getDeckCooldown(String deckId) async {
    await init();
    if (_cooldownBox == null) {
      return List<String>.from(_inMemoryFallback[deckId] ?? const []);
    }
    final raw = _cooldownBox!.get(deckId);
    if (raw is! List) return const <String>[];

    return raw.map((e) => e.toString()).toList();
  }

  Future<void> appendSessionWords(
    String deckId,
    Iterable<String> sessionWords,
  ) async {
    await init();

    final existing = await getDeckCooldown(deckId);
    final queue = List<String>.from(existing);

    for (final word in sessionWords) {
      final normalized = normalizeWord(word);
      if (normalized.isEmpty) continue;
      queue.add(normalized);
    }

    final capped = _capFifo(queue, AppConfig.cooldownCapacityPerDeck);
    if (_cooldownBox == null) {
      _inMemoryFallback[deckId] = capped;
    } else {
      await _cooldownBox!.put(deckId, capped);
    }
  }

  Future<void> clearDeckCooldown(String deckId) async {
    await init();
    if (_cooldownBox == null) {
      _inMemoryFallback.remove(deckId);
    } else {
      await _cooldownBox!.delete(deckId);
    }
  }

  Future<void> clearAll() async {
    await init();
    if (_cooldownBox == null) {
      _inMemoryFallback.clear();
    } else {
      await _cooldownBox!.clear();
    }
  }

  List<String> _capFifo(List<String> values, int capacity) {
    if (values.length <= capacity) return values;
    return values.sublist(values.length - capacity);
  }
}
