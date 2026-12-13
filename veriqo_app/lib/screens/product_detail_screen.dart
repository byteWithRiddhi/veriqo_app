import 'package:material_ui/material_ui.dart';
import 'package:veriqo_app/models/product.dart';
import 'package:veriqo_app/services/app_state.dart';
import 'package:veriqo_app/services/suitability_service.dart';
import 'package:veriqo_app/theme/app_colors.dart';
import 'package:veriqo_app/widgets/aspect_sentiment_bar.dart';
import 'package:veriqo_app/widgets/product_image_box.dart';

/// Comprehensive product details screen displaying specifications,
/// aspect-level sentiment breakdown, strengths & weaknesses, review excerpts,
/// and explainable priority suitability scoring.
class ProductDetailScreen extends StatefulWidget {
  const ProductDetailScreen({super.key, required this.productId});

  final String productId;

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  int _selectedGalleryIndex = 0;

  @override
  Widget build(BuildContext context) {
    final appState = VeriqoScope.of(context);
    final product = appState.products
        .where((p) => p.id == widget.productId)
        .firstOrNull;

    if (product == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Product Details')),
        body: const Center(child: Text('Product not found.')),
      );
    }

    final isSaved = appState.isSaved(product.id);
    final isComparing = appState.isInComparison(product.id);
    final weights = appState.weightsFor(product.category);
    final suitability = SuitabilityService.evaluate(
      product: product,
      rawWeights: weights,
    );

    final gallery = product.imageGallery.isNotEmpty
        ? product.imageGallery
        : [product.imageAsset];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          product.brand,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            icon: Icon(
              isSaved ? Icons.bookmark_rounded : Icons.bookmark_outline_rounded,
              color: isSaved ? AppColors.tealDark : AppColors.deepNavy,
            ),
            tooltip: isSaved ? 'Remove from Saved' : 'Save Product',
            onPressed: () => appState.toggleSaved(product.id),
          ),
          IconButton(
            icon: Icon(
              isComparing
                  ? Icons.compare_arrows_rounded
                  : Icons.add_circle_outline_rounded,
              color: isComparing ? AppColors.tealDark : AppColors.deepNavy,
            ),
            tooltip: isComparing ? 'Remove from Compare' : 'Add to Compare',
            onPressed: () {
              final error = appState.toggleCompare(product.id);
              if (error != null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(error),
                    backgroundColor: AppColors.deepNavy,
                  ),
                );
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      appState.isInComparison(product.id)
                          ? 'Added to comparison list (${appState.compareIds.length}/3)'
                          : 'Removed from comparison list',
                    ),
                    duration: const Duration(seconds: 1),
                  ),
                );
              }
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        children: [
          // Image Gallery with Dot Indicator
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                ProductImageBox(
                  product: product,
                  height: 220,
                  width: double.infinity,
                  borderRadius: 0,
                ),
                if (gallery.length > 1) ...[
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(gallery.length, (idx) {
                      final isActive = idx == _selectedGalleryIndex;
                      return GestureDetector(
                        onTap: () =>
                            setState(() => _selectedGalleryIndex = idx),
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          width: isActive ? 16 : 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: isActive
                                ? AppColors.tealPrimary
                                : AppColors.borderLight,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 8),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Header: Category, Name, Price, Rating
          Text(
            '${product.brand.toUpperCase()} • ${product.category.label.toUpperCase()}',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
              color: AppColors.tealDark,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            product.name,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.deepNavy,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Text(
                product.formattedDemoPriceInr,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppColors.deepNavy,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.softLavender,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  'Demo Price',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AppColors.deepNavy,
                  ),
                ),
              ),
              const Spacer(),
              const Icon(
                Icons.star_rounded,
                size: 18,
                color: AppColors.starGold,
              ),
              const SizedBox(width: 3),
              Text(
                '${product.demoRating}',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                ' (${product.demoReviewCount} demo reviews)',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Action Buttons: Save & Add to Compare
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => appState.toggleSaved(product.id),
                  icon: Icon(
                    isSaved
                        ? Icons.bookmark_added_rounded
                        : Icons.bookmark_add_outlined,
                    size: 18,
                  ),
                  label: Text(isSaved ? 'Saved' : 'Save for Later'),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: isSaved
                        ? AppColors.softLavender
                        : Colors.transparent,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () {
                    final error = appState.toggleCompare(product.id);
                    if (error != null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(error),
                          backgroundColor: AppColors.deepNavy,
                        ),
                      );
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            appState.isInComparison(product.id)
                                ? 'Added to comparison list (${appState.compareIds.length}/3)'
                                : 'Removed from comparison list',
                          ),
                          duration: const Duration(seconds: 1),
                        ),
                      );
                    }
                  },
                  icon: Icon(
                    isComparing
                        ? Icons.check_circle_rounded
                        : Icons.compare_arrows_rounded,
                    size: 18,
                  ),
                  label: Text(isComparing ? 'Comparing' : 'Add to Compare'),
                  style: FilledButton.styleFrom(
                    backgroundColor: isComparing
                        ? AppColors.tealDark
                        : AppColors.deepNavy,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Personalised Suitability Score Card (Research Focus)
          _buildSuitabilityCard(product, suitability),
          const SizedBox(height: 20),

          // Review Sentiment Distribution Bar
          _buildSentimentDistribution(product),
          const SizedBox(height: 20),

          // Aspect-Based Sentiment Breakdown
          _buildAspectBreakdown(product),
          const SizedBox(height: 20),

          // Strengths & Weaknesses
          _buildStrengthsAndWeaknesses(product),
          const SizedBox(height: 20),

          // Specifications
          _buildSpecifications(product),
          const SizedBox(height: 20),

          // Representative Review Excerpts with Provenance
          _buildReviewExcerpts(product),
          const SizedBox(height: 24),

          // Demo Research Disclaimer
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.offWhite,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.borderLight),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.shield_outlined,
                  size: 18,
                  color: AppColors.textMuted,
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Veriqo Academic Notice: Prices, specifications, ratings, and sentiment scores are synthetic demonstration data for research validation. Never interpret suitability scores as guaranteed satisfaction.',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.textMuted,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSuitabilityCard(Product product, SuitabilityResult suitability) {
    return Card(
      color: AppColors.pureWhite,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: suitability.hasSufficientEvidence
                      ? AppColors.tealLight
                      : AppColors.neutralBg,
                  child: Icon(
                    suitability.hasSufficientEvidence
                        ? Icons.insights_rounded
                        : Icons.warning_amber_rounded,
                    color: suitability.hasSufficientEvidence
                        ? AppColors.tealDark
                        : AppColors.neutral,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Personalised Suitability Score',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.deepNavy,
                        ),
                      ),
                      Text(
                        suitability.hasSufficientEvidence
                            ? 'Based on your ${product.category.label} priorities'
                            : 'Review Coverage Safeguard Triggered',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                if (suitability.hasSufficientEvidence)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.deepNavy,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${suitability.score?.round()}%',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.tealLight,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              suitability.explanation,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(
                  Icons.analytics_outlined,
                  size: 14,
                  color: AppColors.tealDark,
                ),
                const SizedBox(width: 4),
                Text(
                  '${(product.reviewCoverage * 100).round()}% review coverage (${product.demoReviewCount} reviews analyzed)',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.tealDark,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSentimentDistribution(Product product) {
    final pos = product.overallPositiveCount;
    final neu = product.overallNeutralCount;
    final neg = product.overallNegativeCount;
    final total = product.totalAspectMentions;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Aspect Sentiment Distribution',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.deepNavy,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Aggregate sentiment across all $total identified aspect mentions',
              style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: SizedBox(
                height: 12,
                child: total == 0
                    ? Container(color: AppColors.borderLight)
                    : Row(
                        children: [
                          if (pos > 0)
                            Expanded(
                              flex: pos,
                              child: Container(color: AppColors.positive),
                            ),
                          if (neu > 0)
                            Expanded(
                              flex: neu,
                              child: Container(color: AppColors.neutral),
                            ),
                          if (neg > 0)
                            Expanded(
                              flex: neg,
                              child: Container(color: AppColors.negative),
                            ),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _SentimentCounter(
                  label: 'Positive',
                  count: pos,
                  pct: total > 0 ? (pos * 100 ~/ total) : 0,
                  color: AppColors.positive,
                ),
                _SentimentCounter(
                  label: 'Neutral',
                  count: neu,
                  pct: total > 0 ? (neu * 100 ~/ total) : 0,
                  color: AppColors.neutral,
                ),
                _SentimentCounter(
                  label: 'Negative',
                  count: neg,
                  pct: total > 0 ? (neg * 100 ~/ total) : 0,
                  color: AppColors.negative,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAspectBreakdown(Product product) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Aspect-Based Sentiment Breakdown',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.deepNavy,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Extracted from customer reviews using domain dictionaries & sentiment classification',
              style: TextStyle(fontSize: 12, color: AppColors.textMuted),
            ),
            const SizedBox(height: 12),
            ...product.aspectSentiments.map((aspect) {
              return AspectSentimentBar(aspect: aspect);
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildStrengthsAndWeaknesses(Product product) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.thumb_up_alt_rounded,
                        size: 16,
                        color: AppColors.positive,
                      ),
                      SizedBox(width: 6),
                      Text(
                        'Strengths',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.deepNavy,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ...product.strengths.map(
                    (str) => Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text(
                        '• $str',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.thumb_down_alt_rounded,
                        size: 16,
                        color: AppColors.negative,
                      ),
                      SizedBox(width: 6),
                      Text(
                        'Weaknesses',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.deepNavy,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ...product.weaknesses.map(
                    (w) => Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text(
                        '• $w',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSpecifications(Product product) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Specifications & Details',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.deepNavy,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              product.shortSummary,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 12),
            ...product.specifications.entries.map((spec) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 110,
                      child: Text(
                        spec.key,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        spec.value,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildReviewExcerpts(Product product) {
    if (product.sampleExcerpts.isEmpty) {
      return const SizedBox.shrink();
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Sample Customer Excerpts',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.deepNavy,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Verified aspect extraction samples with provenance labels',
              style: TextStyle(fontSize: 12, color: AppColors.textMuted),
            ),
            const SizedBox(height: 12),
            ...product.sampleExcerpts.map((excerpt) {
              final isPos = excerpt.sentimentLabel.toLowerCase() == 'positive';
              final color = isPos ? AppColors.positive : AppColors.negative;

              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.offWhite,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.borderLight),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '${excerpt.aspectKey.toUpperCase()} • ${excerpt.sentimentLabel}',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: color,
                            ),
                          ),
                        ),
                        const Spacer(),
                        Text(
                          excerpt.reviewDate,
                          style: const TextStyle(
                            fontSize: 10,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '“${excerpt.excerpt}”',
                      style: const TextStyle(
                        fontSize: 12,
                        fontStyle: FontStyle.italic,
                        color: AppColors.textPrimary,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Source: ${excerpt.sourceLabel}',
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

class _SentimentCounter extends StatelessWidget {
  const _SentimentCounter({
    required this.label,
    required this.count,
    required this.pct,
    required this.color,
  });

  final String label;
  final int count;
  final int pct;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          '$pct%',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
        Text(
          '$label ($count)',
          style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
        ),
      ],
    );
  }
}
