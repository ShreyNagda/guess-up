import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:guess_up/data/local/hive/deck_hive.dart';
import 'package:guess_up/domain/models/deck.dart';

class DeckMapper {
  static final RegExp _hexColorPattern = RegExp(
    r'^#([0-9a-fA-F]{6}|[0-9a-fA-F]{8})$',
  );

  static Deck fromFirestore(String id, Map<String, dynamic> data) {
    Deck.validateDeckId(id);

    final rawColor = data['color']?.toString().trim();
    final Color? singleColor =
        rawColor != null && rawColor.isNotEmpty
            ? Color(hexToArgb(rawColor))
            : null;
    final DeckGradient? gradient =
        singleColor == null
            ? _parseGradientFromFirestore(data['gradient'])
            : null;
    final words = _normalizeWordsFromAny(data['words']);

    return Deck(
      id: id,
      name: (data['name']?.toString() ?? '').trim(),
      description: (data['description']?.toString() ?? '').trim(),
      icon: (data['icon']?.toString() ?? '🎮').trim(),
      color: singleColor,
      gradient: gradient,
      isAvailable:
          data['isAvailable'] == null ? true : data['isAvailable'] == true,
      isTrending: data['isTrending'] == true,
      sortOrder: _toInt(data['sortOrder']) ?? 0,
      words: words,
      version: _toInt(data['version']) ?? 1,
      updatedAt: _parseFirestoreDate(data['updatedAt']),
      lastSyncedAt: null,
    );
  }

  // Caller must set updatedAt using serverTimestamp().
  static Map<String, dynamic> toFirestore(Deck deck, {int? version}) {
    final words = Deck.normalizeWords(deck.words);
    final targetVersion = version ?? deck.version;

    return {
      'name': deck.name,
      'description': deck.description,
      'icon': deck.icon,
      'color': deck.mainColorHex,
      'isAvailable': deck.isAvailable,
      'isTrending': deck.isTrending,
      'sortOrder': deck.sortOrder,
      'words': words,
      'wordsCount': words.length,
      'version': targetVersion,
    };
  }

  static Deck fromHive(DeckHive hive) {
    final rawColor = hive.gradient['color']?.toString().trim();
    final Color? singleColor =
        rawColor != null && rawColor.isNotEmpty
            ? Color(hexToArgb(rawColor))
            : null;
    final DeckGradient? gradient =
        singleColor == null ? _parseGradientFromMap(hive.gradient) : null;
    return Deck(
      id: hive.id,
      name: hive.name,
      description: hive.description,
      icon: hive.icon,
      color: singleColor,
      gradient: gradient,
      isAvailable: hive.isAvailable,
      isTrending: hive.isTrending,
      sortOrder: hive.sortOrder,
      words: Deck.normalizeWords(hive.words),
      version: hive.version,
      updatedAt:
          hive.updatedAtMs == null
              ? null
              : DateTime.fromMillisecondsSinceEpoch(hive.updatedAtMs!),
      lastSyncedAt:
          hive.lastSyncedAtMs == null
              ? null
              : DateTime.fromMillisecondsSinceEpoch(hive.lastSyncedAtMs!),
    );
  }

  static DeckHive toHive(Deck deck) {
    Deck.validateDeckId(deck.id);
    return DeckHive(
      id: deck.id,
      name: deck.name,
      description: deck.description,
      icon: deck.icon,
      gradient: {
        'color': deck.mainColorHex,
        'type': deck.gradient.type.name,
        'begin': deck.gradient.begin,
        'end': deck.gradient.end,
        'colors': deck.gradient.colors.map(argbToHex).toList(),
        'stops': deck.gradient.stops,
      },
      isAvailable: deck.isAvailable,
      isTrending: deck.isTrending,
      sortOrder: deck.sortOrder,
      words: Deck.normalizeWords(deck.words),
      version: deck.version,
      updatedAtMs: deck.updatedAt?.millisecondsSinceEpoch,
      lastSyncedAtMs: deck.lastSyncedAt?.millisecondsSinceEpoch,
    );
  }

  static DeckGradient _parseGradientFromFirestore(dynamic raw) {
    if (raw is List) {
      // Backward compatibility: legacy gradient list from Firestore.
      final colors = raw.map(hexToArgb).toList();
      return DeckGradient(colors: colors);
    }

    if (raw is Map<String, dynamic>) {
      return _parseGradientFromMap(raw);
    }

    if (raw is Map) {
      return _parseGradientFromMap(raw.cast<String, dynamic>());
    }

    return DeckGradient(colors: const [0xFFFFD600, 0xFFFF8F00]);
  }

  static DeckGradient _parseGradientFromMap(Map<String, dynamic> map) {
    final String typeRaw = (map['type']?.toString() ?? 'linear').trim();
    final type =
        typeRaw == GradientType.radial.name
            ? GradientType.radial
            : GradientType.linear;

    final String begin = (map['begin']?.toString() ?? 'topLeft').trim();
    final String end = (map['end']?.toString() ?? 'bottomRight').trim();

    final rawColors = map['colors'];
    final List<int> colors;
    if (rawColors is List && rawColors.isNotEmpty) {
      colors = rawColors.map(hexToArgb).toList();
    } else {
      colors = const [0xFFFFD600, 0xFFFF8F00];
    }

    final rawStops = map['stops'];
    List<double>? stops;
    if (rawStops is List) {
      stops = rawStops.map((e) => (e as num).toDouble()).toList();
    }

    return DeckGradient(
      type: type,
      begin: begin,
      end: end,
      colors: colors,
      stops: stops,
    );
  }

  static DateTime? _parseFirestoreDate(dynamic input) {
    if (input is Timestamp) {
      return input.toDate();
    }
    if (input is DateTime) {
      return input;
    }
    if (input == null) {
      return null;
    }
    return DateTime.tryParse(input.toString());
  }

  static List<String> _normalizeWordsFromAny(dynamic raw) {
    if (raw is! List) return const <String>[];
    return Deck.normalizeWords(raw.map((e) => e.toString()).toList());
  }

  static int? _toInt(dynamic input) {
    if (input is int) return input;
    if (input is num) return input.toInt();
    if (input == null) return null;
    return int.tryParse(input.toString());
  }

  static int hexToArgb(dynamic input) {
    final value = input?.toString() ?? '';
    if (!_hexColorPattern.hasMatch(value)) {
      throw FormatException(
        'Invalid gradient color "$value". Expected #RRGGBB or #AARRGGBB.',
      );
    }

    final raw = value.substring(1);
    if (raw.length == 6) {
      return int.parse('FF$raw', radix: 16);
    }
    return int.parse(raw, radix: 16);
  }

  static String argbToHex(int argb) {
    final hex = argb.toRadixString(16).padLeft(8, '0').toUpperCase();
    return '#$hex';
  }
}
