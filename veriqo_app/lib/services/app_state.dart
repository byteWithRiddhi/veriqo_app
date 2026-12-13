import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:veriqo_app/models/auth_models.dart';
import 'package:veriqo_app/models/product.dart';
import 'package:veriqo_app/repositories/api_product_repository.dart';
import 'package:veriqo_app/repositories/product_repository.dart';
import 'package:veriqo_app/services/auth_service.dart';
import 'package:veriqo_app/services/backend_sync_service.dart';
import 'package:veriqo_app/services/local_storage_service.dart';

/// Application-wide state container managing:
/// - Authentication session (JWT or explicit offline demo mode)
/// - Product catalogue & categories (live Flask API with offline fallback)
/// - Persistent saved products
/// - Comparison list (2-3 items of same category) & comparison history
/// - Normalised aspect priority preferences
/// - User profile & navigation/search filter bridge
class AppState extends ChangeNotifier {
  AppState({
    required this.repository,
    LocalStorageService? storageService,
    AuthService? authService,
    ApiProductRepository? apiRepository,
    BackendSyncService? syncService,
    bool initialOfflineDemoMode = false,
  }) : _storage = storageService ?? LocalStorageService(),
       _authService = authService ?? AuthService(),
       _apiRepository = apiRepository ?? ApiProductRepository(),
       _syncService = syncService ?? BackendSyncService(),
       _isOfflineDemoMode = initialOfflineDemoMode,
       _aspectWeights = {
         ProductCategory.smartphones: {
           'camera': 30,
           'battery': 25,
           'display': 15,
           'performance': 15,
           'design': 5,
           'build_quality': 5,
           'price': 5,
         },
         ProductCategory.headphones: {
           'sound_quality': 30,
           'noise_cancellation': 25,
           'comfort': 15,
           'battery': 15,
           'connectivity': 5,
           'build_quality': 5,
           'price': 5,
         },
         ProductCategory.smartwatches: {
           'display': 25,
           'battery': 25,
           'fitness_tracking': 20,
           'comfort': 10,
           'connectivity': 10,
           'build_quality': 5,
           'price': 5,
         },
         ProductCategory.laptops: {
           'performance': 30,
           'display': 20,
           'battery': 20,
           'keyboard_trackpad': 10,
           'thermals': 10,
           'build_quality': 5,
           'price': 5,
         },
         ProductCategory.skincare: {
           'texture': 15,
           'absorption': 15,
           'hydration': 15,
           'moisturization': 10,
           'fragrance': 10,
           'skin_feel': 10,
           'irritation_experience': 10,
           'acne_experience': 5,
           'packaging': 5,
           'ingredient_experience': 5,
           'value_for_money': 10,
         },
       };

  final ProductRepository repository;
  final LocalStorageService _storage;
  final AuthService _authService;
  final ApiProductRepository _apiRepository;
  final BackendSyncService _syncService;

  List<Product> _products = const [];
  bool _isLoading = false;
  String? _errorMessage;
  bool _usingLiveBackend = false;
  int _selectedTabIndex = 0;

  AuthUser? _authUser;
  bool _isOfflineDemoMode;

  Set<String> _savedIds = <String>{};
  List<String> _compareIds = <String>[];
  List<ComparisonRecord> _comparisonHistory = const [];
  Map<ProductCategory, Map<String, double>> _aspectWeights;
  UserProfile _userProfile = UserProfile.demoDefault();

  // Search filter bridge
  ProductCategory? _activeSearchCategory;
  String _activeSearchQuery = '';

  List<Product> get products => _products;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get usingLiveBackend => _usingLiveBackend;
  int get selectedTabIndex => _selectedTabIndex;
  AuthUser? get authUser => _authUser;
  bool get isAuthenticated => _authUser != null;
  bool get isOfflineDemoMode => _isOfflineDemoMode;
  bool get hasActiveSession => isAuthenticated || _isOfflineDemoMode;
  String? get authToken => _authService.currentToken;
  AuthService get authService => _authService;

  Set<String> get savedIds => Set.unmodifiable(_savedIds);
  List<String> get compareIds => List.unmodifiable(_compareIds);
  List<ComparisonRecord> get comparisonHistory =>
      List.unmodifiable(_comparisonHistory);
  UserProfile get userProfile => _userProfile;
  ProductCategory? get activeSearchCategory => _activeSearchCategory;
  String get activeSearchQuery => _activeSearchQuery;

  List<Product> get savedProducts =>
      _products.where((p) => _savedIds.contains(p.id)).toList();

  List<Product> get compareProducts => _compareIds
      .map((id) => _products.where((p) => p.id == id).firstOrNull)
      .whereType<Product>()
      .toList();

  List<Product> get featuredProducts =>
      _products.where((p) => p.isFeatured).toList();

  List<Product> get trendingProducts =>
      _products.where((p) => p.isTrending).toList();

  Future<bool> restoreSession() async {
    if (_isOfflineDemoMode) return true;
    final user = await _authService.restoreSession();
    if (user != null) {
      _authUser = user;
      _isOfflineDemoMode = false;
      _userProfile = user.toUserProfile();
      await loadProducts();
      return true;
    }
    return false;
  }

  Future<AuthUser> signIn({
    required String email,
    required String password,
    bool rememberMe = false,
  }) async {
    final result = await _authService.login(
      email: email,
      password: password,
      rememberMe: rememberMe,
    );
    _authUser = result.user;
    _isOfflineDemoMode = false;
    _userProfile = result.user.toUserProfile();
    _selectedTabIndex = 0;
    notifyListeners();
    unawaited(loadProducts());
    return result.user;
  }

  Future<AuthUser> signUp({
    required String name,
    required String email,
    required String mobile,
    required String password,
    String? address,
  }) async {
    return _authService.register(
      name: name,
      email: email,
      mobile: mobile,
      password: password,
      address: address,
    );
  }

  void enterOfflineDemoMode() {
    _authUser = null;
    _isOfflineDemoMode = true;
    _usingLiveBackend = false;
    _userProfile = UserProfile.demoDefault();
    _selectedTabIndex = 0;
    notifyListeners();
    loadProducts();
  }

  Future<void> logout() async {
    await _authService.logout();
    _authUser = null;
    _isOfflineDemoMode = false;
    _usingLiveBackend = false;
    _selectedTabIndex = 0;
    _userProfile = UserProfile.demoDefault();
    notifyListeners();
  }

  Future<void> loadProducts() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final token = _authService.currentToken;
      if (_authUser != null && token != null && token.isNotEmpty) {
        try {
          await _apiRepository.syncCategories();
          final remoteProducts = await _apiRepository.getAllProducts();
          if (remoteProducts.isNotEmpty) {
            _products = remoteProducts;
            _usingLiveBackend = true;
            _savedIds = await _syncService.fetchSavedIds(token);
            _comparisonHistory = await _syncService.fetchComparisonHistory(token);
            _aspectWeights = await _syncService.fetchPreferences(
              token,
              _aspectWeights,
            );
            return;
          }
        } catch (_) {
          // Gracefully fall back to local demonstration repository if unreachable
        }
      }

      _usingLiveBackend = false;
      _products = await repository.getAllProducts();
      _savedIds = await _storage.loadSavedIds();
      _comparisonHistory = await _storage.loadComparisonHistory();
      if (_authUser == null) {
        _userProfile = await _storage.loadProfile();
      }
      _aspectWeights = await _storage.loadPreferences(_aspectWeights);
    } catch (error) {
      _errorMessage = 'Could not load catalogue: $error';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void setTabIndex(int index) {
    if (index == _selectedTabIndex) return;
    _selectedTabIndex = index;
    notifyListeners();
  }

  void navigateToSearch({ProductCategory? category, String query = ''}) {
    _activeSearchCategory = category;
    _activeSearchQuery = query;
    _selectedTabIndex = 1; // Tab 1 is Search
    notifyListeners();
  }

  void clearSearchFilterBridge() {
    _activeSearchCategory = null;
    _activeSearchQuery = '';
  }

  bool isSaved(String productId) => _savedIds.contains(productId);

  Future<void> toggleSaved(String productId) async {
    final next = Set<String>.from(_savedIds);
    final added = next.add(productId);
    if (!added) {
      next.remove(productId);
    }
    _savedIds = next;
    notifyListeners();

    final token = _authService.currentToken;
    if (_usingLiveBackend && token != null && token.isNotEmpty) {
      try {
        if (added) {
          await _syncService.addSavedProduct(token, productId);
        } else {
          await _syncService.removeSavedProduct(token, productId);
        }
        return;
      } catch (_) {
        // Fallback to local persistence
      }
    }
    await _storage.saveSavedIds(_savedIds);
  }

  bool isInComparison(String productId) => _compareIds.contains(productId);

  /// Toggles a product in comparison.
  /// Enforces:
  /// 1. Maximum of 3 products
  /// 2. Must be from the same category
  String? toggleCompare(String productId) {
    if (_compareIds.contains(productId)) {
      _compareIds.remove(productId);
      notifyListeners();
      return null;
    }

    if (_compareIds.length >= 3) {
      return 'You can compare up to 3 products at a time.';
    }

    final candidate = _products.where((p) => p.id == productId).firstOrNull;
    if (candidate == null) return 'Product not found.';

    if (_compareIds.isNotEmpty) {
      final firstProduct = _products
          .where((p) => p.id == _compareIds.first)
          .firstOrNull;
      if (firstProduct != null && firstProduct.category != candidate.category) {
        return 'Comparison requires products from the same category (${firstProduct.category.label}).';
      }
    }

    _compareIds.add(productId);
    notifyListeners();
    return null;
  }

  void clearComparison() {
    _compareIds.clear();
    notifyListeners();
  }

  Future<void> saveCurrentComparison() async {
    if (_compareIds.length < 2) return;
    final first = _products.where((p) => p.id == _compareIds.first).firstOrNull;
    if (first == null) return;

    final token = _authService.currentToken;
    if (_usingLiveBackend && token != null && token.isNotEmpty) {
      try {
        final serverRecord = await _syncService.saveComparison(
          token,
          _compareIds,
        );
        if (serverRecord != null) {
          _comparisonHistory = [serverRecord, ..._comparisonHistory]
              .take(10)
              .toList();
          notifyListeners();
          return;
        }
      } catch (_) {
        // Fallback locally
      }
    }

    final record = ComparisonRecord(
      id: 'cmp_${DateTime.now().millisecondsSinceEpoch}',
      category: first.category,
      productIds: List<String>.from(_compareIds),
      savedAtIso: DateTime.now().toIso8601String(),
    );

    final list = [record, ..._comparisonHistory];
    _comparisonHistory = list.take(10).toList();
    notifyListeners();
    await _storage.saveComparisonHistory(_comparisonHistory);
  }

  void loadComparisonRecord(ComparisonRecord record) {
    _compareIds = List<String>.from(record.productIds);
    _selectedTabIndex = 2; // Compare tab
    notifyListeners();
  }

  Map<String, double> weightsFor(ProductCategory category) {
    return Map.unmodifiable(_aspectWeights[category] ?? const {});
  }

  Future<void> updateAspectWeight(
    ProductCategory category,
    String aspectKey,
    double value,
  ) async {
    final map = _aspectWeights[category];
    if (map == null) return;
    map[aspectKey] = value.clamp(0, 100);
    notifyListeners();

    final token = _authService.currentToken;
    if (_usingLiveBackend && token != null && token.isNotEmpty) {
      try {
        await _syncService.updatePreferences(token, category, map);
        return;
      } catch (_) {
        // Fallback locally
      }
    }
    await _storage.savePreferences(_aspectWeights);
  }

  Future<void> updateProfile(UserProfile profile) async {
    if (_authUser != null) {
      final updated = await _authService.updateProfile(
        name: profile.name,
        mobile: profile.phone,
        address: profile.address,
      );
      _authUser = updated;
      _userProfile = updated.toUserProfile();
      notifyListeners();
      return;
    }

    _userProfile = profile;
    notifyListeners();
    await _storage.saveProfile(_userProfile);
  }
}

/// Inherited wrapper exposing [AppState] cleanly down the widget tree.
class VeriqoScope extends InheritedNotifier<AppState> {
  const VeriqoScope({
    super.key,
    required AppState appState,
    required super.child,
  }) : super(notifier: appState);

  static AppState of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<VeriqoScope>();
    assert(scope != null, 'VeriqoScope not found in widget tree.');
    return scope!.notifier!;
  }
}
