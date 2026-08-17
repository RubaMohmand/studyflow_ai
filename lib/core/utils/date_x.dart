/// Date/duration helpers.
///
/// The app deliberately does not depend on `intl`: its version is pinned by
/// the Flutter SDK and causes resolution conflicts across releases. Everything
/// here is a handful of pure functions with no locale data.
class DateX {
  const DateX._();

  static const List<String> weekdayShort = <String>[
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  static const List<String> monthShort = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  /// Stable, sortable day identifier: `2026-08-14`.
  static String dayKey(DateTime date) {
    final String m = date.month.toString().padLeft(2, '0');
    final String d = date.day.toString().padLeft(2, '0');
    return '${date.year}-$m-$d';
  }

  static DateTime parseDayKey(String key) {
    final List<String> parts = key.split('-');
    if (parts.length != 3) return dayStart(DateTime.now());
    return DateTime(
      int.tryParse(parts[0]) ?? DateTime.now().year,
      int.tryParse(parts[1]) ?? 1,
      int.tryParse(parts[2]) ?? 1,
    );
  }

  static DateTime dayStart(DateTime d) => DateTime(d.year, d.month, d.day);

  static String todayKey() => dayKey(DateTime.now());

  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// Whole days between two dates, ignoring time-of-day and DST wobble.
  static int daysBetween(DateTime from, DateTime to) =>
      dayStart(to).difference(dayStart(from)).inDays;

  static DateTime startOfWeek(DateTime d) {
    final DateTime s = dayStart(d);
    return s.subtract(Duration(days: s.weekday - DateTime.monday));
  }

  /// `Fri, 14 Aug`
  static String shortDate(DateTime d) =>
      '${weekdayShort[d.weekday - 1]}, ${d.day} ${monthShort[d.month - 1]}';

  /// `14 Aug 2026`
  static String mediumDate(DateTime d) =>
      '${d.day} ${monthShort[d.month - 1]} ${d.year}';

  /// Minutes-from-midnight to `09:00` (24h — unambiguous for a schedule).
  static String clock(int minutesFromMidnight) {
    final int m = minutesFromMidnight % (24 * 60);
    final String h = (m ~/ 60).toString().padLeft(2, '0');
    final String mm = (m % 60).toString().padLeft(2, '0');
    return '$h:$mm';
  }

  /// `2h 44m`, `44m`, `0m`
  static String duration(int minutes) {
    if (minutes <= 0) return '0m';
    final int h = minutes ~/ 60;
    final int m = minutes % 60;
    if (h == 0) return '${m}m';
    if (m == 0) return '${h}h';
    return '${h}h ${m}m';
  }

  /// `2h 44m` but always shows both parts once past an hour — used for goals.
  static String durationLong(int minutes) {
    final int h = minutes ~/ 60;
    final int m = minutes % 60;
    if (h == 0) return '${m}m';
    return '${h}h ${m}m';
  }

  /// `24:37` — timer display.
  static String timer(int totalSeconds) {
    final int s = totalSeconds < 0 ? 0 : totalSeconds;
    final String mm = (s ~/ 60).toString().padLeft(2, '0');
    final String ss = (s % 60).toString().padLeft(2, '0');
    return '$mm:$ss';
  }

  /// Time-of-day aware greeting used on the dashboard.
  static String greeting([DateTime? now]) {
    final int h = (now ?? DateTime.now()).hour;
    if (h < 5) return 'Still up';
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    if (h < 22) return 'Good evening';
    return 'Good night';
  }

  static String relativeDay(DateTime date) {
    final int diff = daysBetween(DateTime.now(), date);
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Tomorrow';
    if (diff == -1) return 'Yesterday';
    if (diff > 1 && diff < 7) return weekdayShort[date.weekday - 1];
    return shortDate(date);
  }
}
