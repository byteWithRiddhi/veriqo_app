import 'package:veriqo_app/models/product.dart';
import 'package:veriqo_app/services/api_client.dart';
import 'package:veriqo_app/services/api_config.dart';

/// Synchronizes user-scoped preferences, saved products, comparison history,
/// and recommendations with the Flask backend.
class BackendSyncService {
  BackendSyncService({ApiClient? apiClient}) : _api = apiClient ?? ApiClient();

  final ApiClient _api;

  Future<Map<ProductCategory, Map<String, double>>> fetchPreferences(
    String token,
    Map<ProductCategory, Map<String, double>> defaults,
  ) async {
    final res = await _api.get(
      ApiConfig.preferencesEndpoint,
      accessToken: token,
    );
    final data = res['data'] as Map<String, dynamic>? ?? const {};
    final prefs = data['preferences'] as Map<String, dynamic>? ?? const {};

    final result = <ProductCategory, Map<String, double>>{};
    for (final cat in ProductCategory.values) {
      final base = Map<String, double>.from(defaults[cat] ?? const {});
      final catObj = prefs[cat.id];
      if (catObj is Map<String, dynamic>) {
        final raw = catObj['raw_weights'];
        if (raw is Map<String, dynamic>) {
          for (final entry in raw.entries) {
            if (entry.value is num && base.containsKey(entry.key)) {
              base[entry.key] = (entry.value as num).toDouble().clamp(0, 100);
            }
          }
        }
      }
      result[cat] = base;
    }
    return result;
  }

  Future<void> updatePreferences(
    String token,
    ProductCategory category,
    Map<String, double> weights,
  ) async {
    await _api.put(
      ApiConfig.preferencesEndpoint,
      accessToken: token,
      body: {
        'category': category.id,
        'weights': weights,
      },
    );
  }

  Future<Set<String>> fetchSavedIds(String token) async {
    final res = await _api.get(
      '${ApiConfig.savedProductsEndpoint}?per_page=50',
      accessToken: token,
    );
    final data = res['data'] as Map<String, dynamic>? ?? const {};
    final items = data['items'] as List<dynamic>? ?? const [];
    return items
        .whereType<Map<String, dynamic>>()
        .map((e) => e['id']?.toString() ?? '')
        .where((id) => id.isNotEmpty)
        .toSet();
  }

  Future<void> addSavedProduct(String token, String productId) async {
    await _api.post(
      ApiConfig.savedProductsEndpoint,
      accessToken: token,
      body: {'product_id': productId},
    );
  }

  Future<void> removeSavedProduct(String token, String productId) async {
    await _api.delete(
      ApiConfig.savedProductDeleteEndpoint(productId),
      accessToken: token,
    );
  }

  Future<List<ComparisonRecord>> fetchComparisonHistory(String token) async {
    final res = await _api.get(
      ApiConfig.comparisonHistoryEndpoint,
      accessToken: token,
    );
    final data = res['data'] as Map<String, dynamic>? ?? const {};
    final items = data['items'] as List<dynamic>? ?? const [];
    return items
        .whereType<Map<String, dynamic>>()
        .map(ComparisonRecord.fromJson)
        .toList();
  }

  Future<ComparisonRecord?> saveComparison(
    String token,
    List<String> productIds,
  ) async {
    final res = await _api.post(
      ApiConfig.comparisonsEndpoint,
      accessToken: token,
      body: {'product_ids': productIds, 'save_history': true},
    );
    final data = res['data'] as Map<String, dynamic>? ?? const {};
    final saved = data['saved_record'];
    if (saved is Map<String, dynamic>) {
      return ComparisonRecord.fromJson(saved);
    }
    return null;
  }

  Future<Map<String, dynamic>> fetchRecommendations({
    String? token,
    String? category,
    int? maxPrice,
    Map<String, double>? weights,
  }) async {
    final res = await _api.post(
      ApiConfig.recommendationsEndpoint,
      accessToken: token,
      body: {
        'category': ?category,
        'max_price': ?maxPrice,
        'weights': ?weights,
      },
    );
    return res['data'] as Map<String, dynamic>? ?? const {};
  }
}
