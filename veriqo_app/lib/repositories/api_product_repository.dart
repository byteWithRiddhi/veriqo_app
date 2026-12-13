import 'package:veriqo_app/models/category_config.dart';
import 'package:veriqo_app/models/product.dart';
import 'package:veriqo_app/repositories/product_repository.dart';
import 'package:veriqo_app/services/api_client.dart';
import 'package:veriqo_app/services/api_config.dart';

/// REST API implementation of [ProductRepository] backed by Flask `/api/v1`.
class ApiProductRepository implements ProductRepository {
  ApiProductRepository({ApiClient? apiClient})
    : _api = apiClient ?? ApiClient();

  final ApiClient _api;

  Future<void> syncCategories() async {
    final res = await _api.get(ApiConfig.categoriesEndpoint);
    final data = res['data'] as Map<String, dynamic>? ?? const {};
    final raw = data['items'] as List<dynamic>? ?? const [];
    final configs = raw
        .whereType<Map<String, dynamic>>()
        .map(CategoryConfig.fromJson)
        .toList();
    if (configs.isNotEmpty) {
      CategoryRegistry.registerFromApi(configs);
    }
  }

  @override
  Future<List<Product>> getAllProducts() async {
    final res = await _api.get('${ApiConfig.productsEndpoint}?per_page=50');
    final data = res['data'] as Map<String, dynamic>? ?? const {};
    final items = data['items'] as List<dynamic>? ?? const [];
    return items
        .whereType<Map<String, dynamic>>()
        .map(Product.fromJson)
        .toList();
  }

  @override
  Future<List<Product>> getProductsByCategory(ProductCategory category) async {
    final res = await _api.get(
      '${ApiConfig.productsEndpoint}?category=${Uri.encodeComponent(category.id)}&per_page=50',
    );
    final data = res['data'] as Map<String, dynamic>? ?? const {};
    final items = data['items'] as List<dynamic>? ?? const [];
    return items
        .whereType<Map<String, dynamic>>()
        .map(Product.fromJson)
        .toList();
  }

  @override
  Future<Product?> getProductById(String id) async {
    final res = await _api.get(ApiConfig.productDetailsEndpoint(id));
    final data = res['data'] as Map<String, dynamic>? ?? const {};
    final raw = data['product'];
    if (raw is Map<String, dynamic>) {
      return Product.fromJson(raw);
    }
    return null;
  }

  @override
  Future<List<Product>> searchAndFilter(ProductFilter filter) async {
    final params = <String, String>{'per_page': '50'};
    if (filter.query.trim().isNotEmpty) {
      params['q'] = filter.query.trim();
    }
    if (filter.category != null) {
      params['category'] = filter.category!.id;
    }
    if (filter.brand != null && filter.brand!.trim().isNotEmpty) {
      params['brand'] = filter.brand!.trim();
    }
    if (filter.maxPriceInr != null) {
      params['max_price'] = filter.maxPriceInr.toString();
    }
    if (filter.minRating != null) {
      params['min_rating'] = filter.minRating.toString();
    }
    final uri = Uri.parse(
      ApiConfig.productSearchEndpoint,
    ).replace(queryParameters: params);
    final res = await _api.get(uri.toString());
    final data = res['data'] as Map<String, dynamic>? ?? const {};
    final items = data['items'] as List<dynamic>? ?? const [];
    return items
        .whereType<Map<String, dynamic>>()
        .map(Product.fromJson)
        .toList();
  }

  @override
  Future<List<String>> getAvailableBrands({ProductCategory? category}) async {
    final q = category != null
        ? '?category=${Uri.encodeComponent(category.id)}&per_page=50'
        : '?per_page=50';
    final res = await _api.get('${ApiConfig.productsEndpoint}$q');
    final data = res['data'] as Map<String, dynamic>? ?? const {};
    final raw = data['brands'] as List<dynamic>? ?? const [];
    return raw.map((e) => e.toString()).toList();
  }
}
