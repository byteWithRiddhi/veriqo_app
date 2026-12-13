import 'package:material_ui/material_ui.dart';
import 'package:veriqo_app/models/product.dart';
import 'package:veriqo_app/screens/product_detail_screen.dart';
import 'package:veriqo_app/services/app_state.dart';
import 'package:veriqo_app/theme/app_colors.dart';
import 'package:veriqo_app/widgets/product_image_box.dart';
import 'package:veriqo_app/widgets/suitability_badge.dart';

/// Reusable Amazon-inspired product card tailored for Veriqo.
/// Supports standard vertical grid mode and compact horizontal carousel mode.
class ProductCard extends StatelessWidget {
  const ProductCard({
    super.key,
    required this.product,
    this.isHorizontal = false,
    this.cardWidth,
  });

  final Product product;
  final bool isHorizontal;
  final double? cardWidth;

  @override
  Widget build(BuildContext context) {
    final appState = VeriqoScope.of(context);
    final isSaved = appState.isSaved(product.id);
    final isComparing = appState.isInComparison(product.id);
    final weights = appState.weightsFor(product.category);

    void openDetails() {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ProductDetailScreen(productId: product.id),
        ),
      );
    }

    if (isHorizontal) {
      return SizedBox(
        width: cardWidth ?? 220,
        child: Card(
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: openDetails,
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Stack(
                    children: [
                      ProductImageBox(
                        product: product,
                        height: 110,
                        width: double.infinity,
                        borderRadius: 12,
                      ),
                      Positioned(
                        top: 4,
                        right: 4,
                        child: _BookmarkButton(
                          isSaved: isSaved,
                          onPressed: () => appState.toggleSaved(product.id),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    product.brand.toUpperCase(),
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    product.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.deepNavy,
                    ),
                  ),
                  if (product.shortSummary.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      product.shortSummary,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textMuted,
                        height: 1.25,
                      ),
                    ),
                  ],
                  const SizedBox(height: 6),
                  SuitabilityBadge(
                    product: product,
                    rawWeights: weights,
                    compact: true,
                  ),
                  const Spacer(),
                  Row(
                    children: [
                      Text(
                        product.formattedDemoPriceInr,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: AppColors.deepNavy,
                        ),
                      ),
                      const Spacer(),
                      const Icon(
                        Icons.star_rounded,
                        size: 14,
                        color: AppColors.starGold,
                      ),
                      const SizedBox(width: 2),
                      Text(
                        '${product.demoRating}',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    // Standard vertical card (for grids and search results)
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: openDetails,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  ProductImageBox(
                    product: product,
                    height: 130,
                    width: double.infinity,
                    borderRadius: 12,
                  ),
                  Positioned(
                    top: 4,
                    right: 4,
                    child: _BookmarkButton(
                      isSaved: isSaved,
                      onPressed: () => appState.toggleSaved(product.id),
                    ),
                  ),
                  if (isComparing)
                    Positioned(
                      top: 4,
                      left: 4,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.deepNavy,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'Comparing',
                          style: TextStyle(
                            color: AppColors.tealLight,
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '${product.brand.toUpperCase()} • ${product.category.shortLabel.toUpperCase()}',
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                product.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.deepNavy,
                  height: 1.25,
                ),
              ),
              if (product.shortSummary.isNotEmpty) ...[
                const SizedBox(height: 3),
                Text(
                  product.shortSummary,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textMuted,
                    height: 1.25,
                  ),
                ),
              ],
              const SizedBox(height: 6),
              SuitabilityBadge(
                product: product,
                rawWeights: weights,
                compact: true,
              ),
              const Spacer(),
              Row(
                children: [
                  Text(
                    product.formattedDemoPriceInr,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppColors.deepNavy,
                    ),
                  ),
                  const Spacer(),
                  const Icon(
                    Icons.star_rounded,
                    size: 14,
                    color: AppColors.starGold,
                  ),
                  const SizedBox(width: 2),
                  Text(
                    '${product.demoRating}',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    ' (${product.demoReviewCount})',
                    style: const TextStyle(
                      fontSize: 10,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BookmarkButton extends StatelessWidget {
  const _BookmarkButton({required this.isSaved, required this.onPressed});

  final bool isSaved;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: AppColors.pureWhite.withValues(alpha: 0.9),
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: AppColors.deepNavy.withValues(alpha: 0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: IconButton(
        padding: EdgeInsets.zero,
        iconSize: 18,
        icon: Icon(
          isSaved ? Icons.bookmark_rounded : Icons.bookmark_outline_rounded,
          color: isSaved ? AppColors.tealDark : AppColors.textMuted,
        ),
        onPressed: onPressed,
      ),
    );
  }
}
