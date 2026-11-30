import 'dart:math' as math;

/// Utility class for calculating string similarity and edit distances.
class FuzzyMatcher {
  const FuzzyMatcher._();

  /// Calculates Levenshtein edit distance between two strings.
  static int levenshteinDistance(String s1, String s2) {
    if (s1 == s2) return 0;
    if (s1.isEmpty) return s2.length;
    if (s2.isEmpty) return s1.length;

    List<int> v0 = List<int>.generate(s2.length + 1, (i) => i);
    List<int> v1 = List<int>.filled(s2.length + 1, 0);

    for (int i = 0; i < s1.length; i++) {
      v1[0] = i + 1;

      for (int j = 0; j < s2.length; j++) {
        final cost = (s1.codeUnitAt(i) == s2.codeUnitAt(j)) ? 0 : 1;
        v1[j + 1] = math.min(
          v1[j] + 1, // insertion
          math.min(
            v0[j + 1] + 1, // deletion
            v0[j] + cost, // substitution
          ),
        );
      }

      for (int j = 0; j < v0.length; j++) {
        v0[j] = v1[j];
      }
    }

    return v1[s2.length];
  }

  /// Normalized Levenshtein similarity: 1.0 (identical) to 0.0 (completely different).
  static double levenshteinSimilarity(String s1, String s2) {
    if (s1 == s2) return 1.0;
    if (s1.isEmpty || s2.isEmpty) return 0.0;
    final maxLen = math.max(s1.length, s2.length);
    final distance = levenshteinDistance(s1, s2);
    return 1.0 - (distance / maxLen);
  }

  /// Calculates Jaro similarity.
  static double jaroSimilarity(String s1, String s2) {
    if (s1 == s2) return 1.0;
    if (s1.isEmpty || s2.isEmpty) return 0.0;

    final matchDistance = (math.max(s1.length, s2.length) / 2).floor() - 1;
    final s1Matches = List<bool>.filled(s1.length, false);
    final s2Matches = List<bool>.filled(s2.length, false);

    int matches = 0;
    for (int i = 0; i < s1.length; i++) {
      final start = math.max(0, i - matchDistance);
      final end = math.min(i + matchDistance + 1, s2.length);

      for (int j = start; j < end; j++) {
        if (s2Matches[j]) continue;
        if (s1[i] != s2[j]) continue;
        s1Matches[i] = true;
        s2Matches[j] = true;
        matches++;
        break;
      }
    }

    if (matches == 0) return 0.0;

    int transpositions = 0;
    int k = 0;
    for (int i = 0; i < s1.length; i++) {
      if (!s1Matches[i]) continue;
      while (!s2Matches[k]) {
        k++;
      }
      if (s1[i] != s2[k]) {
        transpositions++;
      }
      k++;
    }

    final double m = matches.toDouble();
    return ((m / s1.length) +
            (m / s2.length) +
            ((m - (transpositions / 2.0)) / m)) /
        3.0;
  }

  /// Calculates Jaro-Winkler similarity (giving extra weight to common prefix).
  static double jaroWinklerSimilarity(String s1, String s2,
      {double prefixScale = 0.1}) {
    final jaro = jaroSimilarity(s1, s2);
    if (jaro < 0.7) return jaro;

    int prefixLength = 0;
    final maxPrefix = math.min(4, math.min(s1.length, s2.length));
    for (int i = 0; i < maxPrefix; i++) {
      if (s1[i] == s2[i]) {
        prefixLength++;
      } else {
        break;
      }
    }

    return jaro + (prefixLength * prefixScale * (1.0 - jaro));
  }

  /// Composite similarity combining Jaro-Winkler, Levenshtein and substring match.
  static double compositeSimilarity(String query, String target) {
    final q = query.trim().toLowerCase();
    final t = target.trim().toLowerCase();

    if (q == t) return 1.0;
    if (q.isEmpty || t.isEmpty) return 0.0;

    // Direct containment bonus
    if (t.contains(q) || q.contains(t)) {
      final minLen = math.min(q.length, t.length);
      final maxLen = math.max(q.length, t.length);
      final containmentScore = 0.75 + (0.25 * (minLen / maxLen));
      final jw = jaroWinklerSimilarity(q, t);
      return math.max(containmentScore, jw);
    }

    final jw = jaroWinklerSimilarity(q, t);
    final lev = levenshteinSimilarity(q, t);

    // If Levenshtein edit similarity is too low, words are structurally different
    if (lev < 0.65) return lev;

    return (jw * 0.5) + (lev * 0.5);
  }
}
