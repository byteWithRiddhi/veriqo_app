import 'package:veriqo_app/models/auth_models.dart';
import 'package:veriqo_app/services/api_client.dart';
import 'package:veriqo_app/services/api_config.dart';
import 'package:veriqo_app/services/secure_storage_service.dart';

/// Handles user authentication, JWT session persistence via [SecureStorageService],
/// and profile synchronization against the Flask `/api/v1/auth` API.
class AuthService {
  AuthService({
    ApiClient? apiClient,
    SecureStorageService? secureStorage,
  }) : _api = apiClient ?? ApiClient(),
       _storage = secureStorage ?? SecureStorageService();

  final ApiClient _api;
  final SecureStorageService _storage;

  String? _inMemoryToken;

  String? get currentToken => _inMemoryToken;

  Future<void> initializeConfig() async {
    final overrideUrl = await _storage.readApiBaseUrlOverride();
    if (overrideUrl != null && overrideUrl.isNotEmpty) {
      ApiConfig.setRuntimeBaseUrl(overrideUrl);
    }
  }

  Future<void> saveServerUrl(String? url) async {
    await _storage.saveApiBaseUrlOverride(url);
    ApiConfig.setRuntimeBaseUrl(url);
  }

  Future<AuthUser> register({
    required String name,
    required String email,
    required String mobile,
    required String password,
    String? address,
  }) async {
    final response = await _api.post(
      ApiConfig.registerEndpoint,
      body: {
        'name': name.trim(),
        'email': email.trim(),
        'mobile': mobile.trim(),
        'password': password,
        if (address != null && address.trim().isNotEmpty)
          'address': address.trim(),
      },
    );
    final data = response['data'] as Map<String, dynamic>? ?? const {};
    return AuthUser.fromJson(data['user'] as Map<String, dynamic>? ?? const {});
  }

  Future<AuthLoginResult> login({
    required String email,
    required String password,
    bool rememberMe = false,
  }) async {
    final response = await _api.post(
      ApiConfig.loginEndpoint,
      body: {
        'email': email.trim(),
        'password': password,
        'remember_me': rememberMe,
      },
    );
    final data = response['data'] as Map<String, dynamic>? ?? const {};
    final result = AuthLoginResult.fromJson(data);
    _inMemoryToken = result.accessToken;

    if (result.accessToken.isNotEmpty) {
      await _storage.saveAccessToken(result.accessToken);
    } else {
      await _storage.clearAccessToken();
    }
    return result;
  }

  /// Checks secure storage for a saved JWT and verifies it with `/auth/me`.
  /// Returns `null` when no valid session exists.
  Future<AuthUser?> restoreSession() async {
    await initializeConfig();
    final token = _inMemoryToken ?? await _storage.readAccessToken();
    if (token == null || token.isEmpty) {
      return null;
    }
    try {
      final response = await _api.get(
        ApiConfig.meEndpoint,
        accessToken: token,
      );
      final data = response['data'] as Map<String, dynamic>? ?? const {};
      final user = AuthUser.fromJson(
        data['user'] as Map<String, dynamic>? ?? const {},
      );
      _inMemoryToken = token;
      return user;
    } on ApiException catch (e) {
      if (e.isUnauthorized) {
        _inMemoryToken = null;
        await _storage.clearAccessToken();
      }
      return null;
    }
  }

  Future<AuthUser> updateProfile({
    required String name,
    required String mobile,
    String? address,
  }) async {
    final token = _inMemoryToken ?? await _storage.readAccessToken();
    if (token == null || token.isEmpty) {
      throw const ApiException(
        code: 'AUTH_REQUIRED',
        message: 'You must be signed in to update your profile.',
        statusCode: 401,
      );
    }

    final response = await _api.put(
      ApiConfig.profileEndpoint,
      accessToken: token,
      body: {
        'name': name.trim(),
        'mobile': mobile.trim(),
        'address': (address ?? '').trim(),
      },
    );
    final data = response['data'] as Map<String, dynamic>? ?? const {};
    return AuthUser.fromJson(data['user'] as Map<String, dynamic>? ?? const {});
  }

  Future<Map<String, dynamic>> forgotPasswordDev({
    required String email,
    String? newPassword,
  }) async {
    final response = await _api.post(
      ApiConfig.forgotPasswordDevEndpoint,
      body: {
        'email': email.trim(),
        if (newPassword != null && newPassword.isNotEmpty)
          'new_password': newPassword,
      },
    );
    return response['data'] as Map<String, dynamic>? ?? const {};
  }

  Future<void> logout() async {
    _inMemoryToken = null;
    await _storage.clearAccessToken();
  }
}
