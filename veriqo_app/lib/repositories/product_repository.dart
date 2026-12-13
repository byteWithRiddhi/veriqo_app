import 'package:veriqo_app/models/product.dart';

/// Filter criteria for querying products from any repository implementation.
class ProductFilter {
  const ProductFilter({
    this.query = '',
    this.category,
    this.brand,
    this.maxPriceInr,
    this.minRating,
  });

  final String query;
  final ProductCategory? category;
  final String? brand;
  final int? maxPriceInr;
  final double? minRating;
}

/// Data source abstraction for products and aspect intelligence.
///
/// Keeping UI screens dependent only on [ProductRepository] allows Phase 7
/// to swap [MockProductRepository] for a Flask REST API repository without
/// rewriting UI code.
abstract class ProductRepository {
  Future<List<Product>> getAllProducts();

  Future<List<Product>> getProductsByCategory(ProductCategory category);

  Future<Product?> getProductById(String id);

  Future<List<Product>> searchAndFilter(ProductFilter filter);

  Future<List<String>> getAvailableBrands({ProductCategory? category});
}
