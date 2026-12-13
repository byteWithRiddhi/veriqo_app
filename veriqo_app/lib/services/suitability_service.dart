import 'package:veriqo_app/models/product.dart';

/// Breakdown of one aspect's contribution to the final preference score.
class AspectContribution {
  const AspectContribution({
    required this.aspectKey,
    required this.aspectLabel,
    required this.normalizedWeight,
    required this.aspectScore,
    required this.weightedPoints,
    required this.mentionCount,
  });

  final String aspectKey;
  final String aspectLabel;
  final double normalizedWeight; // 0.0 to 1.0
  final double aspectScore; // 0 to 100
  final double weightedPoints;
  final int mentionCount;
}

/// Explainable preference-alignment output for a single product.
class SuitabilityResult {
  const SuitabilityResult({
    required this.hasSufficientEvidence,
    required this.score,
    required this.reviewCount,
    required this.aspectMentionCount,
    required this.reviewCoverage,
    required this.contributions,
    required this.explanation,
  });

  final bool hasSufficientEvidence;
  final double? score; // 0 to 100 when available
  final int reviewCount;
  final int aspectMentionCount;
  final double reviewCoverage;
  final List<AspectContribution> contributions;
  final String explanation;
}

/// Computes an interpretable preference-alignment score from user aspect
/// weights and product aspect sentiment counts.
///
/// This is NOT an objective product quality guarantee; it reflects how closely
/// available aspect sentiment matches the user's stated priorities.
class SuitabilityService {
  const SuitabilityService._();

  static Map<String, double> normalizeWeights(
    ProductCategory category,
    Map<String, double> rawWeights,
  ) {
    final definitions = category.aspectDefinitions;
    double total = 0;
    for (final def in definitions) {
      total += (rawWeights[def.key] ?? 0).clamp(0, 100);
    }

    if (total <= 0) {
      final uniform = 1.0 / definitions.length;
      return {for (final def in definitions) def.key: uniform};
    }

    return {
      for (final def in definitions)
        def.key: ((rawWeights[def.key] ?? 0).clamp(0, 100)) / total,
    };
  }

  static SuitabilityResult evaluate({
    required Product product,
    required Map<String, double> rawWeights,
  }) {
    if (!product.hasSufficientEvidence) {
      return SuitabilityResult(
        hasSufficientEvidence: false,
        score: null,
        reviewCount: product.demoReviewCount,
        aspectMentionCount: product.totalAspectMentions,
        reviewCoverage: product.reviewCoverage,
        contributions: const [],
        explanation:
            'Insufficient evidence: only ${(product.reviewCoverage * 100).round()}% review coverage (${product.demoReviewCount} demo reviews), below the 40% threshold.',
      );
    }

    final normalized = normalizeWeights(product.category, rawWeights);
    final contributions = <AspectContribution>[];
    double scoreSum = 0;

    for (final def in product.category.aspectDefinitions) {
      final weight = normalized[def.key] ?? 0;
      final sentiment = product.sentimentFor(def.key);
      final aspectScore = sentiment?.scoreOutOf100 ?? 0.0;
      final weightedPoints = aspectScore * weight;
      scoreSum += weightedPoints;
      contributions.add(
        AspectContribution(
          aspectKey: def.key,
          aspectLabel: def.label,
          normalizedWeight: weight,
          aspectScore: aspectScore,
          weightedPoints: weightedPoints,
          mentionCount: sentiment?.totalMentions ?? 0,
        ),
      );
    }

    contributions.sort(
      (a, b) => b.normalizedWeight.compareTo(a.normalizedWeight),
    );
    final topFocus = contributions
        .take(2)
        .map((c) => c.aspectLabel)
        .join(' & ');

    return SuitabilityResult(
      hasSufficientEvidence: true,
      score: scoreSum.clamp(0, 100),
      reviewCount: product.demoReviewCount,
      aspectMentionCount: product.totalAspectMentions,
      reviewCoverage: product.reviewCoverage,
      contributions: contributions,
      explanation:
          'Calculated by multiplying normalised aspect weights (led by $topFocus) with aspect sentiment scores across ${product.demoReviewCount} demo reviews (${product.totalAspectMentions} aspect mentions).',
    );
  }
}
