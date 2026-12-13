import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:veriqo_app/models/product.dart';

/// Persists saved product IDs, comparison history, profile data, and
/// category preference weights locally using [SharedPreferences].
class LocalStorageService {
  static const String _savedIdsKey = 'veriqo_saved_product_ids';
  static const String _comparisonHistoryKey = 'veriqo_comparison_history';
  static const String _profileKey = 'veriqo_demo_profile';
  static const String _preferencesKey = 'veriqo_aspect_preferences';

  Future<Set<String>> loadSavedIds() async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_savedIdsKey) ?? const <String>[];
    return list.toSet();
  }

  Future<void> saveSavedIds(Set<String> ids) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_savedIdsKey, ids.toList());
  }

  Future<List<ComparisonRecord>> loadComparisonHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_comparisonHistoryKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((e) => ComparisonRecord.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> saveComparisonHistory(List<ComparisonRecord> records) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(records.map((r) => r.toJson()).toList());
    await prefs.setString(_comparisonHistoryKey, encoded);
  }

  Future<UserProfile> loadProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_profileKey);
    if (raw == null || raw.isEmpty) return UserProfile.demoDefault();
    try {
      return UserProfile.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return UserProfile.demoDefault();
    }
  }

  Future<void> saveProfile(UserProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_profileKey, jsonEncode(profile.toJson()));
  }

  Future<Map<ProductCategory, Map<String, double>>> loadPreferences(
    Map<ProductCategory, Map<String, double>> defaults,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_preferencesKey);
    if (raw == null || raw.isEmpty) {
      return {
        for (final entry in defaults.entries)
          entry.key: Map<String, double>.from(entry.value),
      };
    }
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final result = <ProductCategory, Map<String, double>>{};
      for (final category in ProductCategory.values) {
        final base = Map<String, double>.from(defaults[category] ?? const {});
        final stored = decoded[category.id];
        if (stored is Map<String, dynamic>) {
          for (final entry in stored.entries) {
            final numVal = entry.value;
            if (numVal is num && base.containsKey(entry.key)) {
              base[entry.key] = numVal.toDouble().clamp(0, 100);
            }
          }
        }
        result[category] = base;
      }
      return result;
    } catch (_) {
      return {
        for (final entry in defaults.entries)
          entry.key: Map<String, double>.from(entry.value),
      };
    }
  }

  Future<void> savePreferences(
    Map<ProductCategory, Map<String, double>> preferences,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final serializable = <String, Map<String, double>>{
      for (final entry in preferences.entries) entry.key.id: entry.value,
    };
    await prefs.setString(_preferencesKey, jsonEncode(serializable));
  }
}
