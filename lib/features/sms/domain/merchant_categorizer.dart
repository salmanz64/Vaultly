import '../../../core/database/app_database.dart';
import '../../../core/domain/enums.dart';
import '../../../core/utils/string_similarity.dart';

enum MerchantMatchKind { none, exact, normalized, substring, fuzzy }

class CategorySuggestion {
  const CategorySuggestion({
    this.categoryId,
    this.confidence = 0,
    this.matchedMerchant,
    this.matchKind = MerchantMatchKind.none,
  });

  final String? categoryId;
  final double confidence;
  final String? matchedMerchant;
  final MerchantMatchKind matchKind;

  bool get hasSuggestion => categoryId != null;

  /// Uncertain or unknown merchants must never be auto-finalised.
  bool get isCertain => hasSuggestion && confidence >= 0.85;
}

class _Candidate {
  const _Candidate({
    required this.mapping,
    required this.confidence,
    required this.kind,
  });

  final MerchantMappingRow mapping;
  final double confidence;
  final MerchantMatchKind kind;
}

/// Suggests a category from the configurable merchant mapping table.
/// Learned/user mappings are preferred and exact matches outrank fuzzy ones.
class MerchantCategorizer {
  const MerchantCategorizer();

  static String normalize(String merchant) {
    var value = merchant.toLowerCase().trim();
    value = value.replaceAll(RegExp(r'[^a-z0-9 ]'), ' ');
    value = value
        .replaceAll(RegExp(
          r'\b(ltd|pvt|private|limited|payments|payment|upi|india|the|stores?)\b'),
            ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    return value;
  }

  static String compact(String merchant) =>
      normalize(merchant).replaceAll(' ', '');

  CategorySuggestion suggest(
    String? merchant,
    List<MerchantMappingRow> mappings,
  ) {
    if (merchant == null || merchant.trim().isEmpty) {
      return const CategorySuggestion();
    }
    final key = normalize(merchant);
    final compactKey = key.replaceAll(' ', '');
    if (key.isEmpty) return const CategorySuggestion();

    final candidates = <_Candidate>[];

    for (final mapping in mappings) {
      if (mapping.categoryId == null) continue;
      final mappingKey = normalize(mapping.merchantKey);
      final compactMappingKey = mappingKey.replaceAll(' ', '');
      if (mappingKey.isEmpty) continue;

      final base = _baseConfidence(mapping);

      if (compactMappingKey == compactKey) {
        candidates.add(_Candidate(
          mapping: mapping,
          confidence: base,
          kind: MerchantMatchKind.exact,
        ));
        continue;
      }
      if (key == mappingKey) {
        candidates.add(_Candidate(
          mapping: mapping,
          confidence: base,
          kind: MerchantMatchKind.normalized,
        ));
        continue;
      }
      final keyTokens = _tokens(key);
      final mappingTokens = _tokens(mappingKey);
      if (keyTokens.isNotEmpty &&
          keyTokens.length == mappingTokens.length &&
          keyTokens.difference(mappingTokens).isEmpty) {
        candidates.add(_Candidate(
          mapping: mapping,
          confidence: base * 0.95,
          kind: MerchantMatchKind.normalized,
        ));
        continue;
      }
      if (compactKey.length >= 3 &&
          (compactKey.contains(compactMappingKey) ||
              compactMappingKey.contains(compactKey))) {
        candidates.add(_Candidate(
          mapping: mapping,
          confidence: base * 0.9,
          kind: MerchantMatchKind.substring,
        ));
        continue;
      }

      final similarity = key.contains(' ') || mappingKey.contains(' ')
          ? StringSimilarity.combined(key, mappingKey)
          : StringSimilarity.levenshteinSimilarity(
              compactKey, compactMappingKey,
            );
      if (similarity >= 0.72) {
        candidates.add(_Candidate(
          mapping: mapping,
          confidence: (base * similarity).clamp(0.0, 1.0).toDouble(),
          kind: MerchantMatchKind.fuzzy,
        ));
      }
    }

    if (candidates.isEmpty) return const CategorySuggestion();
    candidates.sort((a, b) {
      final kindCompare = a.kind.index.compareTo(b.kind.index);
      if (kindCompare != 0) return kindCompare;
      return b.confidence.compareTo(a.confidence);
    });

    final best = candidates.first;
    if (best.confidence < 0.5) return const CategorySuggestion();
    return CategorySuggestion(
      categoryId: best.mapping.categoryId,
      confidence: best.confidence.clamp(0.0, 1.0).toDouble(),
      matchedMerchant: best.mapping.displayName,
      matchKind: best.kind,
    );
  }

  Set<String> _tokens(String value) =>
      value.split(' ').where((part) => part.length >= 2).toSet();

  double _baseConfidence(MerchantMappingRow mapping) {
    var confidence = mapping.confidence;
    if (mapping.source == MerchantSource.learned) {
      confidence += 0.05;
    }
    // A rule that has been confirmed repeatedly is more trustworthy.
    if (mapping.useCount > 1) {
      confidence += (mapping.useCount.clamp(0, 10) / 100).toDouble();
    }
    return confidence.clamp(0.0, 1.0).toDouble();
  }
}
