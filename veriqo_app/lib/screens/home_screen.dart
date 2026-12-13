import 'package:material_ui/material_ui.dart';
import 'package:veriqo_app/models/product.dart';
import 'package:veriqo_app/services/app_state.dart';
import 'package:veriqo_app/theme/app_colors.dart';
import 'package:veriqo_app/widgets/product_card.dart';

/// Home dashboard featuring search entry, promotional hero banner,
/// category shortcuts, featured & trending carousels, and personalised recommendations.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = VeriqoScope.of(context);
    final products = appState.products;

    if (appState.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (appState.errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline_rounded,
                size: 48,
                color: AppColors.negative,
              ),
              const SizedBox(height: 12),
              Text(
                appState.errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textPrimary),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: appState.loadProducts,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    final featured = appState.featuredProducts;
    final trending = appState.trendingProducts;

    return RefreshIndicator(
      onRefresh: appState.loadProducts,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          // Search Entry Bar
          _SearchEntryBar(
            productCount: products.length,
            onSubmitted: (query) {
              appState.navigateToSearch(query: query);
            },
            onTap: () {
              appState.navigateToSearch();
            },
          ),
          const SizedBox(height: 16),

          // Promotional Hero Banner
          _HeroBanner(
            onExploreTap: () {
              appState.navigateToSearch();
            },
          ),
          const SizedBox(height: 20),

          // Category Shortcuts
          _CategoryShortcuts(
            products: products,
            onCategoryTap: (category) {
              appState.navigateToSearch(category: category);
            },
          ),
          const SizedBox(height: 24),

          // Featured Products Carousel
          if (featured.isNotEmpty) ...[
            _SectionHeader(
              title: 'Featured Intelligence Picks',
              subtitle: 'Curated products with comprehensive aspect analysis',
              onSeeAll: () {
                appState.navigateToSearch();
              },
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 245,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: featured.length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (context, index) {
                  return ProductCard(
                    product: featured[index],
                    isHorizontal: true,
                    cardWidth: 200,
                  );
                },
              ),
            ),
            const SizedBox(height: 24),
          ],

          // Trending Products Carousel
          if (trending.isNotEmpty) ...[
            _SectionHeader(
              title: 'Trending in Research',
              subtitle: 'High review volume and active aspect discussions',
              onSeeAll: () {
                appState.navigateToSearch();
              },
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 245,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: trending.length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (context, index) {
                  return ProductCard(
                    product: trending[index],
                    isHorizontal: true,
                    cardWidth: 200,
                  );
                },
              ),
            ),
            const SizedBox(height: 24),
          ],

          // Personalised Recommendations Section
          _SectionHeader(
            title: 'Personalised For You',
            subtitle: 'Ranked by your category priority weights',
            onSeeAll: () {
              appState.navigateToSearch();
            },
          ),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: products.take(6).length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: 0.65,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
            ),
            itemBuilder: (context, index) {
              return ProductCard(product: products[index]);
            },
          ),
        ],
      ),
    );
  }
}

class _SearchEntryBar extends StatelessWidget {
  const _SearchEntryBar({
    required this.productCount,
    required this.onSubmitted,
    required this.onTap,
  });

  final int productCount;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.pureWhite,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.borderLight),
          boxShadow: [
            BoxShadow(
              color: AppColors.deepNavy.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            const Icon(
              Icons.search_rounded,
              color: AppColors.tealPrimary,
              size: 22,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Search $productCount products, brands, or aspects...',
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 14,
                ),
              ),
            ),
            const Icon(Icons.tune_rounded, color: AppColors.textMuted, size: 20),
          ],
        ),
      ),
    );
  }
}

class _HeroBanner extends StatelessWidget {
  const _HeroBanner({required this.onExploreTap});

  final VoidCallback onExploreTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.deepNavy,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.deepNavy.withValues(alpha: 0.2),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -10,
            bottom: -15,
            child: Icon(
              Icons.insights_rounded,
              size: 110,
              color: AppColors.tealPrimary.withValues(alpha: 0.15),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.navySurface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.tealPrimary.withValues(alpha: 0.4),
                  ),
                ),
                child: const Text(
                  'Aspect-Based Decision Support',
                  style: TextStyle(
                    color: AppColors.tealLight,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'See beyond the stars.\nShop with intelligence.',
                style: TextStyle(
                  color: AppColors.pureWhite,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Compare real customer aspect sentiment across cameras, battery, sound, thermals and more.',
                style: TextStyle(
                  color: AppColors.softLavender,
                  fontSize: 12,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.tonal(
                onPressed: onExploreTap,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.tealPrimary,
                  foregroundColor: AppColors.pureWhite,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  textStyle: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                child: const Text('Explore Catalogue'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CategoryShortcuts extends StatelessWidget {
  const _CategoryShortcuts({
    required this.products,
    required this.onCategoryTap,
  });

  final List<Product> products;
  final ValueChanged<ProductCategory> onCategoryTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 108,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: ProductCategory.values.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final category = ProductCategory.values[index];
          final count = products.where((p) => p.category == category).length;
          return SizedBox(
            width: 86,
            child: InkWell(
              onTap: () => onCategoryTap(category),
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
                decoration: BoxDecoration(
                  color: AppColors.pureWhite,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.borderLight),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: AppColors.softLavender,
                      child: Icon(
                        category.icon,
                        color: AppColors.deepNavy,
                        size: 20,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      category.shortLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.deepNavy,
                      ),
                    ),
                    Text(
                      count > 0 ? '$count items' : 'Ready',
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.subtitle,
    required this.onSeeAll,
  });

  final String title;
  final String subtitle;
  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.deepNavy,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
        TextButton(
          onPressed: onSeeAll,
          style: TextButton.styleFrom(
            foregroundColor: AppColors.tealDark,
            padding: EdgeInsets.zero,
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('See all', style: TextStyle(fontWeight: FontWeight.w700)),
              Icon(Icons.arrow_forward_ios_rounded, size: 12),
            ],
          ),
        ),
      ],
    );
  }
}
