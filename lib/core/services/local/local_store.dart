import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Thin typed wrapper over SharedPreferences.
///
/// This is the source of truth while offline: the app writes here first
/// (optimistic UI), then mirrors to the remote store when one is configured.
/// Study progress therefore always survives an app restart, even with no
/// network and no backend.
class LocalStore {
  LocalStore(this._prefs);

  static Future<LocalStore> open() async =>
      LocalStore(await SharedPreferences.getInstance());

  final SharedPreferences _prefs;

  // --- Keys ---------------------------------------------------------------
  static const String kProfile = 'sf.profile';
  static const String kExams = 'sf.exams';
  static const String kPlans = 'sf.plans';
  static const String kSessions = 'sf.sessions';
  static const String kQuizzes = 'sf.quizzes';
  static const String kSubscription = 'sf.subscription';
  static const String kAiUsage = 'sf.ai_usage';
  static const String kSchemaVersion = 'sf.schema';
  static const String kTimerState = 'sf.timer';

  /// Bump when a stored shape changes incompatibly, then handle it in
  /// [migrateIfNeeded].
  static const int schemaVersion = 1;

  Future<void> migrateIfNeeded() async {
    final int stored = _prefs.getInt(kSchemaVersion) ?? 0;
    if (stored == schemaVersion) return;

    // v0 -> v1: first release, nothing to migrate. Future migrations slot in
    // here as sequential if-blocks.
    await _prefs.setInt(kSchemaVersion, schemaVersion);
  }

  Map<String, dynamic>? readMap(String key) {
    final String? raw = _prefs.getString(key);
    if (raw == null || raw.isEmpty) return null;
    try {
      final Object? decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    }
  }

  List<Map<String, dynamic>> readList(String key) {
    final String? raw = _prefs.getString(key);
    if (raw == null || raw.isEmpty) return const <Map<String, dynamic>>[];
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! List) return const <Map<String, dynamic>>[];
      return decoded
          .whereType<Map<dynamic, dynamic>>()
          .map((Map<dynamic, dynamic> e) =>
              e.map((Object? k, Object? v) => MapEntry(k.toString(), v)))
          .toList();
    } catch (_) {
      return const <Map<String, dynamic>>[];
    }
  }

  Future<void> writeMap(String key, Map<String, dynamic> value) =>
      _prefs.setString(key, jsonEncode(value));

  Future<void> writeList(String key, List<Map<String, dynamic>> value) =>
      _prefs.setString(key, jsonEncode(value));

  Future<void> remove(String key) => _prefs.remove(key);

  String? getString(String key) => _prefs.getString(key);
  Future<void> setString(String key, String value) =>
      _prefs.setString(key, value);

  int getInt(String key, [int fallback = 0]) => _prefs.getInt(key) ?? fallback;
  Future<void> setInt(String key, int value) => _prefs.setInt(key, value);

  bool getBool(String key, [bool fallback = false]) =>
      _prefs.getBool(key) ?? fallback;
  Future<void> setBool(String key, bool value) => _prefs.setBool(key, value);

  /// Wipes app data (used by "Reset all data" in Profile). Deliberately only
  /// removes StudyFlow keys rather than calling prefs.clear().
  Future<void> wipe() async {
    for (final String key in <String>[
      kProfile,
      kExams,
      kPlans,
      kSessions,
      kQuizzes,
      kAiUsage,
      kTimerState,
    ]) {
      await _prefs.remove(key);
    }
  }
}
