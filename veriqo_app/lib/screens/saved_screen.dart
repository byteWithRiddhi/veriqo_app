import 'package:material_ui/material_ui.dart';
import 'package:veriqo_app/services/app_state.dart';
import 'package:veriqo_app/theme/app_colors.dart';
import 'package:veriqo_app/widgets/product_card.dart';

/// Screen listing bookmarked products with immediate remove action,
/// persistent storage across app restarts, and an empty state.
class SavedScreen extends StatelessWidget {
  const SavedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = VeriqoScope.of(context);
    final savedProducts = appState.savedProducts;

    return Scaffold(
      appBar: AppBar(title: const Text('Saved Products')),
      body: savedProducts.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircleAvatar(
                      radius: 36,
                      backgroundColor: AppColors.softLavender,
                      child: const Icon(
                        Icons.bookmark_outline_rounded,
                        size: 38,
                        color: AppColors.deepNavy,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'No Saved Products Yet',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.deepNavy,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Tap the bookmark icon on any product card or details screen to save products for decision review.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textMuted,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: () => appState.setTabIndex(0),
                      child: const Text('Explore Catalogue'),
                    ),
                  ],
                ),
              ),
            )
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: Row(
                    children: [
                      Text(
                        '${savedProducts.length} Saved Item${savedProducts.length == 1 ? '' : 's'}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.deepNavy,
                        ),
                      ),
                      const Spacer(),
                      const Text(
                        'Synchronised locally',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.tealDark,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: GridView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                    itemCount: savedProducts.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          childAspectRatio: 0.65,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                        ),
                    itemBuilder: (context, index) {
                      return ProductCard(product: savedProducts[index]);
                    },
                  ),
                ),
              ],
            ),
    );
  }
}
