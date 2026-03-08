/// Dart port of JaroWinkler.ts
/// Used as fallback when TFLite is unavailable or below cosine threshold.
class JaroWinkler {
  static const double threshold = 0.75;
  static const int _prefixScale = 4; // max prefix length for Winkler bonus
  static const double _prefixWeight = 0.1;

  /// Jaro similarity between two strings.
  static double jaro(String s1, String s2) {
    if (s1 == s2) return 1.0;
    if (s1.isEmpty || s2.isEmpty) return 0.0;

    final matchDistance = (s1.length > s2.length ? s1.length : s2.length) ~/ 2 - 1;
    final s1Matches = List<bool>.filled(s1.length, false);
    final s2Matches = List<bool>.filled(s2.length, false);

    int matches = 0;
    int transpositions = 0;

    for (int i = 0; i < s1.length; i++) {
      final start = (i - matchDistance > 0) ? i - matchDistance : 0;
      final end = (i + matchDistance + 1 < s2.length) ? i + matchDistance + 1 : s2.length;

      for (int j = start; j < end; j++) {
        if (s2Matches[j] || s1[i] != s2[j]) continue;
        s1Matches[i] = true;
        s2Matches[j] = true;
        matches++;
        break;
      }
    }

    if (matches == 0) return 0.0;

    int k = 0;
    for (int i = 0; i < s1.length; i++) {
      if (!s1Matches[i]) continue;
      while (!s2Matches[k]) k++;
      if (s1[i] != s2[k]) transpositions++;
      k++;
    }

    final m = matches.toDouble();
    return (m / s1.length + m / s2.length + (m - transpositions / 2) / m) / 3;
  }

  /// Jaro-Winkler similarity — boosts score for common prefix.
  static double jaroWinkler(String s1, String s2) {
    final j = jaro(s1, s2);
    int prefixLen = 0;
    for (int i = 0; i < _prefixScale && i < s1.length && i < s2.length; i++) {
      if (s1[i] == s2[i]) prefixLen++; else break;
    }
    return j + prefixLen * _prefixWeight * (1 - j);
  }

  /// Normalize text: lowercase, strip non-ASCII (identical to Tokenizer).
  static String normalize(String text) {
    return text.toLowerCase().replaceAll(RegExp(r'[^\x00-\x7F]'), '').trim();
  }

  /// Best Jaro-Winkler score of [input] against all [candidates].
  static double bestScore(String input, List<String> candidates) {
    final normInput = normalize(input);
    double best = 0.0;
    for (final c in candidates) {
      final score = jaroWinkler(normInput, normalize(c));
      if (score > best) best = score;
    }
    return best;
  }
}
