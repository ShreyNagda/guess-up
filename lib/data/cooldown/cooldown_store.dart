import 'package:guess_up/core/app_config.dart';
import 'package:guess_up/data/local/hive/hive_boxes.dart';
import 'package:hive_flutter/hive_flutter.dart';

class CooldownStore {
  Box<dynamic>? _cooldownBox;

  Future<void> init() async {
    _cooldownBox ??= await Hive.openBox<dynamic>(HiveBoxes.cooldowns);
  }

  String normalizeWord(String word) {
    return word.toLowerCase().trim().replaceAll(RegExp(r'\s+'), ' ');
  }

  Future<List<String>> getDeckCooldown(String deckId) async {
    await init();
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
    await _cooldownBox!.put(deckId, capped);
  }

  Future<void> clearDeckCooldown(String deckId) async {
    await init();
    await _cooldownBox!.delete(deckId);
  }

  Future<void> clearAll() async {
    await init();
    await _cooldownBox!.clear();
  }

  List<String> _capFifo(List<String> values, int capacity) {
    if (values.length <= capacity) return values;
    return values.sublist(values.length - capacity);
  }
}
