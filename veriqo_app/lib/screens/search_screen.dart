import 'package:material_ui/material_ui.dart';
import 'package:veriqo_app/models/product.dart';
import 'package:veriqo_app/services/app_state.dart';
import 'package:veriqo_app/services/suitability_service.dart';
import 'package:veriqo_app/theme/app_colors.dart';
import 'package:veriqo_app/widgets/product_card.dart';

enum SortOption {
  suitability('Best Match (Suitability)'),
  priceLowToHigh('Price: Low to High'),
  priceHighToLow('Price: High to Low'),
  ratingHighToLow('Customer Rating'),
  reviewCount('Most Reviewed');

  const SortOption(this.label);
  final String label;
}

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();

  ProductCategory? _selectedCategory;
  String? _selectedBrand;
  int? _maxPrice;
  double? _minRating;
  SortOption _selectedSort = SortOption.suitability;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final appState = VeriqoScope.of(context);
      if (appState.activeSearchCategory != null) {
        setState(() {
          _selectedCategory = appState.activeSearchCategory;
        });
      }
      if (appState.activeSearchQuery.isNotEmpty) {
        _searchController.text = appState.activeSearchQuery;
      }
      appState.clearSearchFilterBridge();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearFilters() {
    setState(() {
      _searchController.clear();
      _selectedCategory = null;
      _selectedBrand = null;
      _maxPrice = null;
      _minRating = null;
      _selectedSort = SortOption.suitability;
    });
  }

  bool get _hasActiveFilters =>
      _searchController.text.isNotEmpty ||
      _selectedCategory != null ||
      _selectedBrand != null ||
      _maxPrice != null ||
      _minRating != null ||
      _selectedSort != SortOption.suitability;

  @override
  Widget build(BuildContext context) {
    final appState = VeriqoScope.of(context);
    final allProducts = appState.products;

    // Check if category bridge changed
    if (appState.activeSearchCategory != null &&
        appState.activeSearchCategory != _selectedCategory) {
      _selectedCategory = appState.activeSearchCategory;
      appState.clearSearchFilterBridge();
    }

    // Filter logic
    final query = _searchController.text.trim().toLowerCase();
    final filtered = allProducts.where((product) {
      if (_selectedCategory != null && product.category != _selectedCategory) {
        return false;
      }
      if (_selectedBrand != null &&
          product.brand.toLowerCase() != _selectedBrand!.toLowerCase()) {
        return false;
      }
      if (_maxPrice != null && product.demoPriceInr > _maxPrice!) {
        return false;
      }
      if (_minRating != null && product.demoRating < _minRating!) {
        return false;
      }
      if (query.isNotEmpty) {
        final searchable = [
          product.name,
          product.brand,
          product.category.label,
          product.shortSummary,
          ...product.specifications.values,
        ].join(' ').toLowerCase();
        if (!searchable.contains(query)) {
          return false;
        }
      }
      return true;
    }).toList();

    // Sort logic
    filtered.sort((a, b) {
      switch (_selectedSort) {
        case SortOption.priceLowToHigh:
          return a.demoPriceInr.compareTo(b.demoPriceInr);
        case SortOption.priceHighToLow:
          return b.demoPriceInr.compareTo(a.demoPriceInr);
        case SortOption.ratingHighToLow:
          return b.demoRating.compareTo(a.demoRating);
        case SortOption.reviewCount:
          return b.demoReviewCount.compareTo(a.demoReviewCount);
        case SortOption.suitability:
          final weightsA = appState.weightsFor(a.category);
          final weightsB = appState.weightsFor(b.category);
          final scoreA =
              SuitabilityService.evaluate(
                product: a,
                rawWeights: weightsA,
              ).score ??
              0.0;
          final scoreB =
              SuitabilityService.evaluate(
                product: b,
                rawWeights: weightsB,
              ).score ??
              0.0;
          return scoreB.compareTo(scoreA);
      }
    });

    // Available brands for selected category
    final availableBrands =
        allProducts
            .where(
              (p) =>
                  _selectedCategory == null || p.category == _selectedCategory,
            )
            .map((p) => p.brand)
            .toSet()
            .toList()
          ..sort();

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Top Search Input Bar
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: TextField(
                controller: _searchController,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Search product, brand or feature...',
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: AppColors.tealPrimary,
                  ),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded, size: 20),
                          onPressed: () {
                            _searchController.clear();
                            setState(() {});
                          },
                        )
                      : null,
                ),
              ),
            ),

            // Horizontal Category Selector Chips
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: const Text('All Categories'),
                      selected: _selectedCategory == null,
                      onSelected: (selected) {
                        if (selected) {
                          setState(() {
                            _selectedCategory = null;
                            _selectedBrand = null;
                          });
                        }
                      },
                    ),
                  ),
                  ...ProductCategory.values.map((category) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        avatar: Icon(category.icon, size: 16),
                        label: Text(category.shortLabel),
                        selected: _selectedCategory == category,
                        onSelected: (selected) {
                          setState(() {
                            _selectedCategory = selected ? category : null;
                            _selectedBrand = null;
                          });
                        },
                      ),
                    );
                  }),
                ],
              ),
            ),
            const SizedBox(height: 8),

            // Secondary Filter Controls (Sort & Brand/Price filters)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  // Sort dropdown
                  Expanded(
                    child: Container(
                      height: 38,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        color: AppColors.pureWhite,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.borderLight),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<SortOption>(
                          value: _selectedSort,
                          isDense: true,
                          isExpanded: true,
                          icon: const Icon(
                            Icons.arrow_drop_down_rounded,
                            size: 20,
                          ),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.deepNavy,
                          ),
                          onChanged: (val) {
                            if (val != null) {
                              setState(() => _selectedSort = val);
                            }
                          },
                          items: SortOption.values.map((option) {
                            return DropdownMenuItem(
                              value: option,
                              child: Text(option.label, maxLines: 1),
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),

                  // Brand filter button
                  OutlinedButton.icon(
                    onPressed: () => _showFilterSheet(context, availableBrands),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      minimumSize: const Size(0, 38),
                      backgroundColor:
                          (_selectedBrand != null ||
                              _maxPrice != null ||
                              _minRating != null)
                          ? AppColors.softLavender
                          : AppColors.pureWhite,
                    ),
                    icon: const Icon(Icons.tune_rounded, size: 16),
                    label: Text(
                      _selectedBrand ?? 'Filters',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),

                  if (_hasActiveFilters) ...[
                    const SizedBox(width: 6),
                    IconButton(
                      tooltip: 'Reset all filters',
                      icon: const Icon(Icons.refresh_rounded, size: 20),
                      onPressed: _clearFilters,
                    ),
                  ],
                ],
              ),
            ),

            // Result count banner
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
              child: Row(
                children: [
                  Text(
                    'Showing ${filtered.length} products',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textMuted,
                    ),
                  ),
                  const Spacer(),
                  if (_hasActiveFilters)
                    InkWell(
                      onTap: _clearFilters,
                      child: const Text(
                        'Clear filters',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.tealDark,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const Divider(height: 1),

            // Products Grid or Empty State
            Expanded(
              child: filtered.isEmpty
                  ? _buildEmptyState()
                  : GridView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                      itemCount: filtered.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            childAspectRatio: 0.65,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                          ),
                      itemBuilder: (context, index) {
                        return ProductCard(product: filtered[index]);
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 36,
              backgroundColor: AppColors.softLavender,
              child: const Icon(
                Icons.search_off_rounded,
                size: 38,
                color: AppColors.deepNavy,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'No Products Found',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.deepNavy,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'No products match your current search terms and filter criteria.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppColors.textMuted),
            ),
            const SizedBox(height: 18),
            FilledButton.tonal(
              onPressed: _clearFilters,
              child: const Text('Reset All Filters'),
            ),
          ],
        ),
      ),
    );
  }

  void _showFilterSheet(BuildContext context, List<String> brands) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.pureWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                20,
                20,
                MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text(
                        'Filter Products',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.deepNavy,
                        ),
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: () {
                          setSheetState(() {
                            _selectedBrand = null;
                            _maxPrice = null;
                            _minRating = null;
                          });
                          setState(() {});
                        },
                        child: const Text('Reset'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Brand selection
                  const Text(
                    'Brand',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      FilterChip(
                        label: const Text('All Brands'),
                        selected: _selectedBrand == null,
                        onSelected: (selected) {
                          setSheetState(() => _selectedBrand = null);
                          setState(() {});
                        },
                      ),
                      ...brands.map((brand) {
                        return FilterChip(
                          label: Text(brand),
                          selected: _selectedBrand == brand,
                          onSelected: (selected) {
                            setSheetState(
                              () => _selectedBrand = selected ? brand : null,
                            );
                            setState(() {});
                          },
                        );
                      }),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Price filters
                  const Text(
                    'Maximum Demo Price',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    children: [
                      FilterChip(
                        label: const Text('Any Price'),
                        selected: _maxPrice == null,
                        onSelected: (_) {
                          setSheetState(() => _maxPrice = null);
                          setState(() {});
                        },
                      ),
                      FilterChip(
                        label: const Text('Under ₹5,000'),
                        selected: _maxPrice == 5000,
                        onSelected: (val) {
                          setSheetState(() => _maxPrice = val ? 5000 : null);
                          setState(() {});
                        },
                      ),
                      FilterChip(
                        label: const Text('Under ₹35,000'),
                        selected: _maxPrice == 35000,
                        onSelected: (val) {
                          setSheetState(() => _maxPrice = val ? 35000 : null);
                          setState(() {});
                        },
                      ),
                      FilterChip(
                        label: const Text('Under ₹70,000'),
                        selected: _maxPrice == 70000,
                        onSelected: (val) {
                          setSheetState(() => _maxPrice = val ? 70000 : null);
                          setState(() {});
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Rating filter
                  const Text(
                    'Minimum Rating',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    children: [
                      FilterChip(
                        label: const Text('All Ratings'),
                        selected: _minRating == null,
                        onSelected: (_) {
                          setSheetState(() => _minRating = null);
                          setState(() {});
                        },
                      ),
                      FilterChip(
                        label: const Text('4.0 ★ & above'),
                        selected: _minRating == 4.0,
                        onSelected: (val) {
                          setSheetState(() => _minRating = val ? 4.0 : null);
                          setState(() {});
                        },
                      ),
                      FilterChip(
                        label: const Text('4.5 ★ & above'),
                        selected: _minRating == 4.5,
                        onSelected: (val) {
                          setSheetState(() => _minRating = val ? 4.5 : null);
                          setState(() {});
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),

                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Apply Filters'),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
