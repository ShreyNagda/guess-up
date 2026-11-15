class SessionWordTracker {
  final Set<String> _seen = <String>{};

  static String normalizeWord(String word) {
    return word.toLowerCase().trim().replaceAll(RegExp(r'\s+'), ' ');
  }

  bool contains(String word) => _seen.contains(normalizeWord(word));

  void add(String word) {
    final normalized = normalizeWord(word);
    if (normalized.isNotEmpty) {
      _seen.add(normalized);
    }
  }

  void addAll(Iterable<String> words) {
    for (final word in words) {
      add(word);
    }
  }

  Set<String> snapshot() => Set<String>.from(_seen);

  void clear() => _seen.clear();
}
