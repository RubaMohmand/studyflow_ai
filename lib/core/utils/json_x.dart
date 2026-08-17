/// Defensive JSON readers.
///
/// Every model and every AI response funnels through these, so a malformed or
/// hallucinated payload degrades to a sane default instead of throwing deep
/// inside a widget build.
class JsonX {
  const JsonX._();

  static String str(Object? v, [String fallback = '']) {
    if (v is String) return v;
    if (v == null) return fallback;
    return v.toString();
  }

  static int integer(Object? v, [int fallback = 0]) {
    if (v is int) return v;
    if (v is double) return v.round();
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v) ?? double.tryParse(v)?.round() ?? fallback;
    return fallback;
  }

  static double real(Object? v, [double fallback = 0]) {
    if (v is double) return v;
    if (v is num) return v.toDouble();
    if (v is String) return double.tryParse(v) ?? fallback;
    return fallback;
  }

  static bool flag(Object? v, [bool fallback = false]) {
    if (v is bool) return v;
    if (v is num) return v != 0;
    if (v is String) {
      final String s = v.toLowerCase();
      if (s == 'true' || s == '1' || s == 'yes') return true;
      if (s == 'false' || s == '0' || s == 'no') return false;
    }
    return fallback;
  }

  static DateTime? date(Object? v) {
    if (v is DateTime) return v;
    if (v is int) return DateTime.fromMillisecondsSinceEpoch(v);
    if (v is String && v.isNotEmpty) return DateTime.tryParse(v);
    return null;
  }

  static Map<String, dynamic> map(Object? v) {
    if (v is Map<String, dynamic>) return v;
    if (v is Map) return v.map((Object? k, Object? val) => MapEntry(k.toString(), val));
    return <String, dynamic>{};
  }

  static List<Map<String, dynamic>> mapList(Object? v) {
    if (v is! List) return const <Map<String, dynamic>>[];
    return v
        .whereType<Object>()
        .map(map)
        .where((Map<String, dynamic> m) => m.isNotEmpty)
        .toList();
  }

  static List<String> strList(Object? v) {
    if (v is! List) return const <String>[];
    return v.map((Object? e) => str(e)).where((String s) => s.isNotEmpty).toList();
  }

  /// Clamp helper used all over the AI validation layer.
  static double clamp01(double v) => v.isNaN ? 0 : v.clamp(0.0, 1.0).toDouble();
}
