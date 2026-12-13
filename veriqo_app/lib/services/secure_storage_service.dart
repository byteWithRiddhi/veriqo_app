import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Abstraction over secure key-value storage so widget tests can inject
/// an in-memory store without requiring native platform channels.
abstract class SecureKeyValueStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

class FlutterSecureKeyValueStore implements SecureKeyValueStore {
  FlutterSecureKeyValueStore({FlutterSecureStorage? storage})
    : _storage =
          storage ??
          const FlutterSecureStorage(
            aOptions: AndroidOptions(),
          );

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

class InMemorySecureStore implements SecureKeyValueStore {
  final Map<String, String> _data = {};

  @override
  Future<String?> read(String key) async => _data[key];

  @override
  Future<void> write(String key, String value) async {
    _data[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    _data.remove(key);
  }
}

/// Manages encrypted storage of JWT tokens and backend URL overrides.
/// Never stores plaintext passwords.
class SecureStorageService {
  SecureStorageService({SecureKeyValueStore? store})
    : _store = store ?? FlutterSecureKeyValueStore();

  static const String _jwtKey = 'veriqo_jwt_access_token';
  static const String _apiUrlKey = 'veriqo_api_base_url_override';

  final SecureKeyValueStore _store;

  Future<String?> readAccessToken() async {
    try {
      return await _store.read(_jwtKey);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveAccessToken(String token) async {
    await _store.write(_jwtKey, token);
  }

  Future<void> clearAccessToken() async {
    try {
      await _store.delete(_jwtKey);
    } catch (_) {
      // Ignore cleanup errors if store is empty or unavailable.
    }
  }

  Future<String?> readApiBaseUrlOverride() async {
    try {
      return await _store.read(_apiUrlKey);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveApiBaseUrlOverride(String? url) async {
    final trimmed = url?.trim() ?? '';
    if (trimmed.isEmpty) {
      await _store.delete(_apiUrlKey);
    } else {
      await _store.write(_apiUrlKey, trimmed);
    }
  }
}
