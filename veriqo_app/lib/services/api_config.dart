/// Configurable REST API settings and endpoint paths for Flask backend integration.
///
/// Override at build time using:
/// `flutter run --dart-define=VERIQO_API_BASE_URL=http://192.168.1.10:5000`
/// Or configure at runtime on the Sign In screen for physical phone testing.
class ApiConfig {
  ApiConfig._();

  static const String _envBaseUrl = String.fromEnvironment(
    'VERIQO_API_BASE_URL',
    defaultValue: 'http://127.0.0.1:5000',
  );

  static String? _runtimeOverrideBaseUrl;

  static String get baseUrl {
    final raw = (_runtimeOverrideBaseUrl?.trim().isNotEmpty ?? false)
        ? _runtimeOverrideBaseUrl!.trim()
        : _envBaseUrl;
    return raw.endsWith('/') ? raw.substring(0, raw.length - 1) : raw;
  }

  static void setRuntimeBaseUrl(String? url) {
    final trimmed = url?.trim() ?? '';
    _runtimeOverrideBaseUrl = trimmed.isEmpty ? null : trimmed;
  }

  static const String apiPrefix = '/api/v1';

  static String get healthEndpoint => '$baseUrl$apiPrefix/health';
  static String get registerEndpoint => '$baseUrl$apiPrefix/auth/register';
  static String get loginEndpoint => '$baseUrl$apiPrefix/auth/login';
  static String get meEndpoint => '$baseUrl$apiPrefix/auth/me';
  static String get profileEndpoint => '$baseUrl$apiPrefix/auth/profile';
  static String get forgotPasswordDevEndpoint =>
      '$baseUrl$apiPrefix/auth/forgot-password-dev';

  static String get categoriesEndpoint => '$baseUrl$apiPrefix/categories';
  static String get productsEndpoint => '$baseUrl$apiPrefix/products';
  static String get productSearchEndpoint => '$baseUrl$apiPrefix/products/search';
  static String productDetailsEndpoint(String id) =>
      '$baseUrl$apiPrefix/products/$id';
  static String productReviewsEndpoint(String id) =>
      '$baseUrl$apiPrefix/products/$id/reviews';
  static String productAnalysisEndpoint(String id) =>
      '$baseUrl$apiPrefix/analysis/products/$id';
  static String get recommendationsEndpoint =>
      '$baseUrl$apiPrefix/recommendations';
  static String get preferencesEndpoint => '$baseUrl$apiPrefix/preferences';
  static String get savedProductsEndpoint => '$baseUrl$apiPrefix/saved-products';
  static String savedProductDeleteEndpoint(String productId) =>
      '$baseUrl$apiPrefix/saved-products/$productId';
  static String get comparisonsEndpoint => '$baseUrl$apiPrefix/comparisons';
  static String get comparisonHistoryEndpoint =>
      '$baseUrl$apiPrefix/comparisons/history';
  static String get assistantEndpoint => '$baseUrl$apiPrefix/assistant';
}
