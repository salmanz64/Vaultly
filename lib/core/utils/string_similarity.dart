/// Small, dependency-free string similarity helpers used by merchant matching.
abstract final class StringSimilarity {
  static int levenshtein(String a, String b) {
    if (a == b) return 0;
    if (a.isEmpty) return b.length;
    if (b.isEmpty) return a.length;

    var previous = List<int>.generate(b.length + 1, (i) => i);
    for (var i = 1; i <= a.length; i++) {
      final current = <int>[i];
      for (var j = 1; j <= b.length; j++) {
        final cost = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1;
        current.add([
          current[j - 1] + 1,
          previous[j] + 1,
          previous[j - 1] + cost,
        ].reduce((x, y) => x < y ? x : y));
      }
      previous = current;
    }
    return previous[b.length];
  }

  static double levenshteinSimilarity(String a, String b) {
    if (a.isEmpty && b.isEmpty) return 1;
    final maxLength = a.length > b.length ? a.length : b.length;
    if (maxLength == 0) return 1;
    return (1 - levenshtein(a, b) / maxLength).clamp(0.0, 1.0).toDouble();
  }

  /// Jaccard-style token overlap, tolerant of word order ("big basket" vs
  /// "basket big").
  static double tokenSimilarity(String a, String b) {
    final aTokens = a.split(' ').where((t) => t.length >= 2).toSet();
    final bTokens = b.split(' ').where((t) => t.length >= 2).toSet();
    if (aTokens.isEmpty || bTokens.isEmpty) return 0;
    final intersection = aTokens.intersection(bTokens).length;
    final union = aTokens.union(bTokens).length;
    return union == 0 ? 0 : intersection / union;
  }

  static double combined(String a, String b) {
    final edit = levenshteinSimilarity(a, b);
    final tokens = tokenSimilarity(a, b);
    return (edit * 0.4 + tokens * 0.6).clamp(0.0, 1.0).toDouble();
  }
}
