import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Thin wrapper around [SharedPreferences] that exposes synchronous reads.
///
/// Call [LocalStorage.init] once in `main()` before `runApp`; every getter
/// below assumes the instance is ready.
class LocalStorage {
  LocalStorage._();

  static late SharedPreferences _prefs;

  /// Safe to call more than once (tests re-init with fresh mock values).
  static Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  // --- Writes ---
  static Future<bool> setString(String key, String value) =>
      _prefs.setString(key, value);
  static Future<bool> setBool(String key, bool value) =>
      _prefs.setBool(key, value);
  static Future<bool> setInt(String key, int value) =>
      _prefs.setInt(key, value);
  static Future<bool> setDouble(String key, double value) =>
      _prefs.setDouble(key, value);
  static Future<bool> setStringList(String key, List<String> value) =>
      _prefs.setStringList(key, value);

  static Future<bool> setMap(String key, Map<String, dynamic> value) {
    try {
      return _prefs.setString(key, json.encode(value));
    } catch (_) {
      return Future.value(false);
    }
  }

  // --- Reads ---
  static String? getString(String key) => _prefs.getString(key);
  static bool? getBool(String key) => _prefs.getBool(key);
  static int? getInt(String key) => _prefs.getInt(key);
  static double? getDouble(String key) => _prefs.getDouble(key);
  static List<String>? getStringList(String key) => _prefs.getStringList(key);

  static Map<String, dynamic>? getMap(String key) {
    final raw = _prefs.getString(key);
    if (raw == null) return null;
    try {
      return json.decode(raw) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  // --- Deletes ---
  static Future<bool> remove(String key) => _prefs.remove(key);
  static Future<bool> clear() => _prefs.clear();
}
