import 'package:flutter/material.dart';

/// The StudyFlow colour system, exposed as a [ThemeExtension] so every widget
/// reads the same tokens in both light and dark mode.
///
/// Dark is the primary, designed-first surface. Light is a true companion
/// theme (not an inversion) that keeps the same accent identity.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.isDark,
    required this.background,
    required this.backgroundAlt,
    required this.surface,
    required this.surfaceAlt,
    required this.surfaceHigh,
    required this.border,
    required this.borderStrong,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.accent,
    required this.accentAlt,
    required this.accentSoft,
    required this.success,
    required this.warning,
    required this.danger,
    required this.shadow,
  });

  final bool isDark;

  /// Page background (#0B0B10 in dark).
  final Color background;

  /// Secondary background used for gradient falloff.
  final Color backgroundAlt;

  /// Standard card (#15151D in dark).
  final Color surface;

  /// Slightly raised card / inner well.
  final Color surfaceAlt;

  /// Highest elevation — sheets, popovers, selected states.
  final Color surfaceHigh;

  final Color border;
  final Color borderStrong;

  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;

  /// Gradient start — violet.
  final Color accent;

  /// Gradient end — indigo/blue.
  final Color accentAlt;

  /// Tinted accent for washes and low-emphasis fills.
  final Color accentSoft;

  final Color success;
  final Color warning;
  final Color danger;
  final Color shadow;

  // ---------------------------------------------------------------------
  // Derived tokens
  // ---------------------------------------------------------------------

  /// The signature purple -> indigo sweep. Used sparingly: primary CTA,
  /// progress rings, and one hero element per screen.
  LinearGradient get accentGradient => LinearGradient(
        colors: [accent, accentAlt],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );

  LinearGradient get accentGradientSoft => LinearGradient(
        colors: [accent.withOpacity(0.16), accentAlt.withOpacity(0.10)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );

  /// Minimal glass: a barely-there vertical sheen over a blurred backdrop.
  LinearGradient get glassGradient => LinearGradient(
        colors: isDark
            ? [Colors.white.withOpacity(0.055), Colors.white.withOpacity(0.018)]
            : [Colors.white.withOpacity(0.92), Colors.white.withOpacity(0.72)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );

  LinearGradient get borderGradient => LinearGradient(
        colors: isDark
            ? [Colors.white.withOpacity(0.14), Colors.white.withOpacity(0.03)]
            : [Colors.black.withOpacity(0.08), Colors.black.withOpacity(0.02)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );

  List<BoxShadow> get cardShadow => [
        BoxShadow(
          color: shadow,
          blurRadius: 28,
          offset: const Offset(0, 12),
          spreadRadius: -8,
        ),
      ];

  List<BoxShadow> glowShadow(Color color, {double strength = 1}) => [
        BoxShadow(
          color: color.withOpacity((isDark ? 0.42 : 0.28) * strength),
          blurRadius: 32 * strength,
          offset: Offset(0, 10 * strength),
          spreadRadius: -6,
        ),
      ];

  /// Per-subject accents. Chosen to stay legible on both #0B0B10 and #F6F6F9.
  static const List<Color> subjectAccents = <Color>[
    Color(0xFF7C5CFF), // violet
    Color(0xFF4D7CFE), // indigo
    Color(0xFF22D3EE), // cyan
    Color(0xFF34D399), // emerald
    Color(0xFFFBBF24), // amber
    Color(0xFFFB7185), // rose
    Color(0xFFA78BFA), // lavender
    Color(0xFFF472B6), // pink
  ];

  Color subjectColor(int index) =>
      subjectAccents[index.abs() % subjectAccents.length];

  LinearGradient subjectGradient(int index) {
    final Color base = subjectColor(index);
    final Color next = subjectColor(index + 1);
    return LinearGradient(
      colors: [base, Color.lerp(next, base, 0.45)!],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );
  }

  // ---------------------------------------------------------------------
  // Presets
  // ---------------------------------------------------------------------

  static const AppPalette dark = AppPalette(
    isDark: true,
    background: Color(0xFF0B0B10),
    backgroundAlt: Color(0xFF0E0E16),
    surface: Color(0xFF15151D),
    surfaceAlt: Color(0xFF1B1B25),
    surfaceHigh: Color(0xFF22222E),
    border: Color(0x14FFFFFF),
    borderStrong: Color(0x24FFFFFF),
    textPrimary: Color(0xFFF6F6F9),
    textSecondary: Color(0xFFA2A2B4),
    textTertiary: Color(0xFF6C6C7C),
    accent: Color(0xFF7C5CFF),
    accentAlt: Color(0xFF4D7CFE),
    accentSoft: Color(0xFFA78BFA),
    success: Color(0xFF34D399),
    warning: Color(0xFFFBBF24),
    danger: Color(0xFFF87171),
    shadow: Color(0x80000000),
  );

  static const AppPalette light = AppPalette(
    isDark: false,
    background: Color(0xFFF6F6F9),
    backgroundAlt: Color(0xFFEDEDF4),
    surface: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFF3F3F8),
    surfaceHigh: Color(0xFFFFFFFF),
    border: Color(0x14000000),
    borderStrong: Color(0x1F000000),
    textPrimary: Color(0xFF12121A),
    textSecondary: Color(0xFF5A5A6E),
    textTertiary: Color(0xFF8C8C9E),
    accent: Color(0xFF6D4AF5),
    accentAlt: Color(0xFF3B6BF3),
    accentSoft: Color(0xFF8B6DF7),
    success: Color(0xFF10B981),
    warning: Color(0xFFD97706),
    danger: Color(0xFFE11D48),
    shadow: Color(0x14101024),
  );

  @override
  AppPalette copyWith({
    bool? isDark,
    Color? background,
    Color? backgroundAlt,
    Color? surface,
    Color? surfaceAlt,
    Color? surfaceHigh,
    Color? border,
    Color? borderStrong,
    Color? textPrimary,
    Color? textSecondary,
    Color? textTertiary,
    Color? accent,
    Color? accentAlt,
    Color? accentSoft,
    Color? success,
    Color? warning,
    Color? danger,
    Color? shadow,
  }) {
    return AppPalette(
      isDark: isDark ?? this.isDark,
      background: background ?? this.background,
      backgroundAlt: backgroundAlt ?? this.backgroundAlt,
      surface: surface ?? this.surface,
      surfaceAlt: surfaceAlt ?? this.surfaceAlt,
      surfaceHigh: surfaceHigh ?? this.surfaceHigh,
      border: border ?? this.border,
      borderStrong: borderStrong ?? this.borderStrong,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textTertiary: textTertiary ?? this.textTertiary,
      accent: accent ?? this.accent,
      accentAlt: accentAlt ?? this.accentAlt,
      accentSoft: accentSoft ?? this.accentSoft,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      danger: danger ?? this.danger,
      shadow: shadow ?? this.shadow,
    );
  }

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    Color c(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppPalette(
      isDark: t < 0.5 ? isDark : other.isDark,
      background: c(background, other.background),
      backgroundAlt: c(backgroundAlt, other.backgroundAlt),
      surface: c(surface, other.surface),
      surfaceAlt: c(surfaceAlt, other.surfaceAlt),
      surfaceHigh: c(surfaceHigh, other.surfaceHigh),
      border: c(border, other.border),
      borderStrong: c(borderStrong, other.borderStrong),
      textPrimary: c(textPrimary, other.textPrimary),
      textSecondary: c(textSecondary, other.textSecondary),
      textTertiary: c(textTertiary, other.textTertiary),
      accent: c(accent, other.accent),
      accentAlt: c(accentAlt, other.accentAlt),
      accentSoft: c(accentSoft, other.accentSoft),
      success: c(success, other.success),
      warning: c(warning, other.warning),
      danger: c(danger, other.danger),
      shadow: c(shadow, other.shadow),
    );
  }
}

/// Ergonomic access: `context.palette.accent`, `context.text.titleLarge`.
extension AppThemeContext on BuildContext {
  AppPalette get palette =>
      Theme.of(this).extension<AppPalette>() ?? AppPalette.dark;

  TextTheme get text => Theme.of(this).textTheme;

  MediaQueryData get mq => MediaQuery.of(this);

  /// True on compact phones (e.g. 5" devices) — used to soften type scale
  /// and vertical rhythm rather than letting layouts overflow.
  bool get isCompact => MediaQuery.of(this).size.width < 360;

  bool get isWide => MediaQuery.of(this).size.width >= 600;
}
