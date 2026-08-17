import 'dart:math';

/// Collision-resistant ids without pulling in the `uuid` package.
///
/// Format: `<prefix>_<base36 millis><6 random base36 chars>` — sortable by
/// creation time, which is handy when ids end up as Firestore document keys.
class IdGen {
  IdGen._();

  static final Random _random = Random();
  static const String _alphabet = '0123456789abcdefghijklmnopqrstuvwxyz';

  static String next([String prefix = 'id']) {
    final String stamp =
        DateTime.now().millisecondsSinceEpoch.toRadixString(36);
    final String tail = List<String>.generate(
      6,
      (_) => _alphabet[_random.nextInt(_alphabet.length)],
    ).join();
    return '${prefix}_$stamp$tail';
  }
}
