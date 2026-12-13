import 'package:material_ui/material_ui.dart';
import 'package:veriqo_app/models/product.dart';
import 'package:veriqo_app/screens/product_detail_screen.dart';
import 'package:veriqo_app/services/app_state.dart';
import 'package:veriqo_app/services/suitability_service.dart';
import 'package:veriqo_app/theme/app_colors.dart';
import 'package:veriqo_app/widgets/product_image_box.dart';

/// Side-by-side comparison screen for 2-3 products from the same category.
/// Compares specifications, demo prices, aspect sentiment, and suitability scores.
class CompareScreen extends StatelessWidget {
  const CompareScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = VeriqoScope.of(context);
    final compareProducts = appState.compareProducts;
    final history = appState.comparisonHistory;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Product Comparison'),
        actions: [
          if (compareProducts.isNotEmpty)
            TextButton(
              onPressed: appState.clearComparison,
              child: const Text('Clear All'),
            ),
        ],
      ),
      body: compareProducts.isEmpty
          ? _buildEmptyState(context, appState, history)
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              children: [
                // Top Action & Category Banner
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.softLavender,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.lavenderBorder),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        compareProducts.first.category.icon,
                        color: AppColors.deepNavy,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Comparing ${compareProducts.length} ${compareProducts.first.category.label}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.deepNavy,
                          ),
                        ),
                      ),
                      if (compareProducts.length >= 2)
                        FilledButton.tonal(
                          onPressed: () async {
                            await appState.saveCurrentComparison();
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Comparison saved to history!'),
                                  duration: Duration(seconds: 1),
                                ),
                              );
                            }
                          },
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            minimumSize: const Size(0, 32),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.save_outlined, size: 14),
                              SizedBox(width: 4),
                              Text('Save', style: TextStyle(fontSize: 11)),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Side-by-side product cards
                _buildProductColumns(context, appState, compareProducts),
                const SizedBox(height: 20),

                // Aspect sentiment comparison
                _buildAspectComparison(appState, compareProducts),
                const SizedBox(height: 20),

                // Specifications comparison
                _buildSpecsComparison(compareProducts),
                const SizedBox(height: 20),

                // Strengths and Weaknesses comparison
                _buildStrengthsWeaknessesComparison(compareProducts),
                const SizedBox(height: 30),

                // Saved Comparison History section
                if (history.isNotEmpty) ...[
                  const Divider(),
                  const SizedBox(height: 12),
                  const Text(
                    'Saved Comparison History',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.deepNavy,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...history.map((record) {
                    final names = record.productIds
                        .map((id) {
                          return appState.products
                                  .where((p) => p.id == id)
                                  .firstOrNull
                                  ?.name ??
                              id;
                        })
                        .join(' vs ');

                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor: AppColors.softLavender,
                        child: Icon(
                          record.category.icon,
                          color: AppColors.deepNavy,
                          size: 18,
                        ),
                      ),
                      title: Text(
                        names,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        '${record.category.label} • ${record.savedAtIso.split('T').first}',
                        style: const TextStyle(fontSize: 11),
                      ),
                      trailing: TextButton(
                        onPressed: () => appState.loadComparisonRecord(record),
                        child: const Text('Restore'),
                      ),
                    );
                  }),
                ],
              ],
            ),
    );
  }

  Widget _buildEmptyState(
    BuildContext context,
    AppState appState,
    List<ComparisonRecord> history,
  ) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 40, 24, 96),
      children: [
        Center(
          child: CircleAvatar(
            radius: 36,
            backgroundColor: AppColors.softLavender,
            child: const Icon(
              Icons.compare_arrows_rounded,
              size: 38,
              color: AppColors.deepNavy,
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Compare Products Side-by-Side',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: AppColors.deepNavy,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Select 2 or 3 products from the same category to contrast specifications, customer aspect sentiment, and personalised priority suitability.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            color: AppColors.textMuted,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 24),
        Center(
          child: FilledButton.icon(
            onPressed: () => appState.setTabIndex(0),
            icon: const Icon(Icons.shopping_bag_outlined, size: 18),
            label: const Text('Browse Products on Home'),
          ),
        ),
        if (history.isNotEmpty) ...[
          const SizedBox(height: 36),
          const Divider(),
          const SizedBox(height: 16),
          const Text(
            'Previous Comparison Sessions',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.deepNavy,
            ),
          ),
          const SizedBox(height: 10),
          ...history.map((record) {
            final names = record.productIds
                .map((id) {
                  return appState.products
                          .where((p) => p.id == id)
                          .firstOrNull
                          ?.name ??
                      id;
                })
                .join(' vs ');

            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: Icon(record.category.icon, color: AppColors.tealDark),
                title: Text(
                  names,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(
                  '${record.category.label} • ${record.savedAtIso.split('T').first}',
                  style: const TextStyle(fontSize: 11),
                ),
                trailing: FilledButton.tonal(
                  onPressed: () => appState.loadComparisonRecord(record),
                  child: const Text('Open'),
                ),
              ),
            );
          }),
        ],
      ],
    );
  }

  Widget _buildProductColumns(
    BuildContext context,
    AppState appState,
    List<Product> products,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: products.map((p) {
            final weights = appState.weightsFor(p.category);
            final suitability = SuitabilityService.evaluate(
              product: p,
              rawWeights: weights,
            );

            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Column(
                  children: [
                    Stack(
                      children: [
                        ProductImageBox(
                          product: p,
                          height: 100,
                          width: double.infinity,
                          borderRadius: 10,
                        ),
                        Positioned(
                          top: 2,
                          right: 2,
                          child: InkWell(
                            onTap: () => appState.toggleCompare(p.id),
                            child: Container(
                              padding: const EdgeInsets.all(3),
                              decoration: const BoxDecoration(
                                color: AppColors.pureWhite,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.close_rounded,
                                size: 14,
                                color: AppColors.negative,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      p.name,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.deepNavy,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      p.formattedDemoPriceInr,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: AppColors.deepNavy,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.star_rounded,
                          size: 13,
                          color: AppColors.starGold,
                        ),
                        Text(
                          '${p.demoRating} (${p.demoReviewCount})',
                          style: const TextStyle(fontSize: 10),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: suitability.hasSufficientEvidence
                            ? AppColors.tealLight
                            : AppColors.neutralBg,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        suitability.hasSufficientEvidence
                            ? '${suitability.score?.round()}% Match'
                            : 'Safeguard',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: suitability.hasSufficientEvidence
                              ? AppColors.tealDark
                              : AppColors.neutral,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextButton(
                      style: TextButton.styleFrom(padding: EdgeInsets.zero),
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                ProductDetailScreen(productId: p.id),
                          ),
                        );
                      },
                      child: const Text(
                        'Details',
                        style: TextStyle(fontSize: 11),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildAspectComparison(AppState appState, List<Product> products) {
    final category = products.first.category;
    final aspects = category.aspectDefinitions;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Aspect Sentiment Comparison',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.deepNavy,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Positive percentage and total review mentions per aspect',
              style: TextStyle(fontSize: 11, color: AppColors.textMuted),
            ),
            const SizedBox(height: 12),
            ...aspects.map((aspect) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      aspect.label,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: products.map((p) {
                        final sentiment = p.sentimentFor(aspect.key);
                        final posPct = sentiment != null
                            ? (sentiment.positiveShare * 100).round()
                            : 0;
                        final total = sentiment?.totalMentions ?? 0;

                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.offWhite,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Column(
                                children: [
                                  Text(
                                    '$posPct%',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                      color: posPct >= 70
                                          ? AppColors.positive
                                          : (posPct >= 40
                                                ? AppColors.neutral
                                                : AppColors.negative),
                                    ),
                                  ),
                                  Text(
                                    '$total mentions',
                                    style: const TextStyle(
                                      fontSize: 9,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }).toList(),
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

  Widget _buildSpecsComparison(List<Product> products) {
    final allKeys = <String>{};
    for (final p in products) {
      allKeys.addAll(p.specifications.keys);
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Specifications Comparison',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.deepNavy,
              ),
            ),
            const SizedBox(height: 10),
            ...allKeys.map((key) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      key,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: products.map((p) {
                        final val = p.specifications[key] ?? '—';
                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Text(
                              val,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textPrimary,
                                height: 1.3,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const Divider(height: 12),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildStrengthsWeaknessesComparison(List<Product> products) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Key Strengths & Trade-offs',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.deepNavy,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: products.map((p) {
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Strengths',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.positive,
                          ),
                        ),
                        const SizedBox(height: 4),
                        ...p.strengths
                            .take(2)
                            .map(
                              (s) => Text(
                                '• $s',
                                style: const TextStyle(
                                  fontSize: 10,
                                  height: 1.3,
                                ),
                              ),
                            ),
                        const SizedBox(height: 8),
                        const Text(
                          'Weaknesses',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.negative,
                          ),
                        ),
                        const SizedBox(height: 4),
                        ...p.weaknesses
                            .take(2)
                            .map(
                              (w) => Text(
                                '• $w',
                                style: const TextStyle(
                                  fontSize: 10,
                                  height: 1.3,
                                ),
                              ),
                            ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}
