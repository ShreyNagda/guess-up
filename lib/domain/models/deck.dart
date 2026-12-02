import 'package:flutter/material.dart';

enum GradientType { linear, radial }

class DeckGradient {
  final GradientType type;
  final String begin;
  final String end;
  final List<int> colors;
  final List<double>? stops;

  DeckGradient({
    this.type = GradientType.linear,
    this.begin = 'topLeft',
    this.end = 'bottomRight',
    required this.colors,
    this.stops,
  }) {
    if (colors.length < 2 || colors.length > 4) {
      throw ArgumentError('DeckGradient.colors must contain 2 to 4 colors.');
    }
    if (stops != null) {
      if (stops!.length != colors.length) {
        throw ArgumentError('DeckGradient.stops must match colors length.');
      }
      double prev = -1;
      for (final stop in stops!) {
        if (stop < 0 || stop > 1) {
          throw ArgumentError('DeckGradient.stops must be in range [0, 1].');
        }
        if (stop <= prev) {
          throw ArgumentError('DeckGradient.stops must be strictly ascending.');
        }
        prev = stop;
      }
    }
  }

  List<Color> get flutterColors => colors.map((c) => Color(c)).toList();

  Alignment get beginAlignment => _parseAlignment(begin, defaultAlignment: Alignment.topLeft);
  Alignment get endAlignment => _parseAlignment(end, defaultAlignment: Alignment.bottomRight);

  static Alignment _parseAlignment(String value, {required Alignment defaultAlignment}) {
    switch (value) {
      case 'topLeft':
        return Alignment.topLeft;
      case 'topCenter':
        return Alignment.topCenter;
      case 'topRight':
        return Alignment.topRight;
      case 'centerLeft':
        return Alignment.centerLeft;
      case 'center':
        return Alignment.center;
      case 'centerRight':
        return Alignment.centerRight;
      case 'bottomLeft':
        return Alignment.bottomLeft;
      case 'bottomCenter':
        return Alignment.bottomCenter;
      case 'bottomRight':
        return Alignment.bottomRight;
      default:
        debugPrint('[DeckGradient] Unknown alignment "$value", falling back to $defaultAlignment');
        return defaultAlignment;
    }
  }

  factory DeckGradient.fromSingleColor(Color color) {
    final baseArgb = color.toARGB32();
    final tonedArgb = Deck.toneDownColor(color).toARGB32();
    return DeckGradient(colors: [baseArgb, tonedArgb]);
  }

  Gradient toFlutterGradient() {
    if (type == GradientType.radial) {
      return RadialGradient(
        colors: flutterColors,
        stops: stops,
        center: beginAlignment,
        radius: 0.85,
      );
    }
    return LinearGradient(
      colors: flutterColors,
      stops: stops,
      begin: beginAlignment,
      end: endAlignment,
    );
  }
}

class Deck {
  static final RegExp deckIdPattern = RegExp(r'^[a-z0-9]+(-[a-z0-9]+)*$');

  final String id;
  final String name;
  final String description;
  final String icon;
  final Color color;
  final DeckGradient gradient;
  final bool isAvailable;
  final bool isTrending;
  final int sortOrder;
  final List<String> words;
  final int version;
  final DateTime? updatedAt;
  final DateTime? lastSyncedAt;

  int get wordsCount => words.length;

  /// Tones down a single base color to create a unified gradient end stop.
  static Color toneDownColor(Color base, [double amount = 0.25]) {
    return Color.lerp(base, Colors.black, amount)!;
  }

  LinearGradient get tonedGradient => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [color, toneDownColor(color)],
  );

  /// Backward-compatibility aliases
  String get title => name;
  Color get primaryColor => color;
  Color get secondaryColor => Color(gradient.colors.last);
  Color get themeColor => primaryColor;
  Color get gradientEndColor => secondaryColor;
  List<Color> get gradientColors => gradient.flutterColors;
  bool get isCustom => id.startsWith('custom');
  String get mainColorHex {
    final hex = gradient.colors.first.toRadixString(16).padLeft(8, '0').toUpperCase();
    return '#${hex.substring(2)}';
  }
  String get gradientEndColorHex {
    final hex = gradient.colors.last.toRadixString(16).padLeft(8, '0').toUpperCase();
    return '#${hex.substring(2)}';
  }

  Deck({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
    Color? color,
    DeckGradient? gradient,
    required this.isAvailable,
    required this.isTrending,
    required this.sortOrder,
    required this.words,
    required this.version,
    this.updatedAt,
    this.lastSyncedAt,
  }) : assert(
         color != null || gradient != null,
         'Either color or gradient must be provided.',
       ),
       color = color ?? Color(gradient!.colors.first),
       gradient = gradient ?? DeckGradient.fromSingleColor(color!);

  Deck copyWith({
    String? id,
    String? name,
    String? description,
    String? icon,
    Color? color,
    DeckGradient? gradient,
    bool? isAvailable,
    bool? isTrending,
    int? sortOrder,
    List<String>? words,
    int? version,
    DateTime? updatedAt,
    DateTime? lastSyncedAt,
  }) {
    final resolvedColor = color ?? (gradient != null ? Color(gradient.colors.first) : this.color);
    final resolvedGradient =
        gradient ?? (color != null ? DeckGradient.fromSingleColor(color) : this.gradient);
    return Deck(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      icon: icon ?? this.icon,
      color: resolvedColor,
      gradient: resolvedGradient,
      isAvailable: isAvailable ?? this.isAvailable,
      isTrending: isTrending ?? this.isTrending,
      sortOrder: sortOrder ?? this.sortOrder,
      words: words ?? this.words,
      version: version ?? this.version,
      updatedAt: updatedAt ?? this.updatedAt,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
    );
  }

  static String slugify(String name) {
    return name
        .toLowerCase()
        .trim()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
  }

  static String generateSlug(String name) => slugify(name);

  static bool isValidSlug(String slug) => deckIdPattern.hasMatch(slug);

  static void validateDeckId(String id) {
    if (!deckIdPattern.hasMatch(id)) {
      throw ArgumentError(
        'Invalid deck id "$id". Must match ${deckIdPattern.pattern}.',
      );
    }
  }

  static List<String> normalizeWords(List<String> rawWords) {
    final normalized = <String>[];
    final seen = <String>{};

    for (final raw in rawWords) {
      final trimmed = raw.trim();
      if (trimmed.isEmpty) continue;

      final dedupeKey = trimmed.toLowerCase();
      if (seen.add(dedupeKey)) {
        normalized.add(trimmed);
      }
    }

    return normalized;
  }
}
