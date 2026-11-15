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
}

class Deck {
  static final RegExp deckIdPattern = RegExp(r'^[a-z0-9]+(-[a-z0-9]+)*$');

  final String id;
  final String name;
  final String description;
  final String icon;
  final DeckGradient gradient;
  final bool isAvailable;
  final bool isTrending;
  final int sortOrder;
  final List<String> words;
  final int version;
  final DateTime? updatedAt;
  final DateTime? lastSyncedAt;

  int get wordsCount => words.length;

  const Deck({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
    required this.gradient,
    required this.isAvailable,
    required this.isTrending,
    required this.sortOrder,
    required this.words,
    required this.version,
    this.updatedAt,
    this.lastSyncedAt,
  });

  Deck copyWith({
    String? id,
    String? name,
    String? description,
    String? icon,
    DeckGradient? gradient,
    bool? isAvailable,
    bool? isTrending,
    int? sortOrder,
    List<String>? words,
    int? version,
    DateTime? updatedAt,
    DateTime? lastSyncedAt,
  }) {
    return Deck(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      icon: icon ?? this.icon,
      gradient: gradient ?? this.gradient,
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
