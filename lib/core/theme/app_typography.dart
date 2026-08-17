
import 'package:flutter/material.dart';

/// Type ramp for StudyFlow.
///
/// Large numbers are the visual anchor of this product (days remaining, timer,
/// XP), so the display sizes are heavy and tightly tracked, while body copy
/// stays generous and readable.
class AppTypography {
  const AppTypography._();

  /// Tabular figures — essential for the timer and any counter that animates,
  /// otherwise digits jitter as they change width.
  static const List<FontFeature> tabular = <FontFeature>[
    FontFeature.tabularFigures(),
  ];

  static TextTheme build({
    required Color primary,
    required Color secondary,
    double scale = 1.0,
  }) {
    TextStyle s(
      double size,
      FontWeight weight, {
      double tracking = 0,
      double height = 1.2,
      Color? color,
    }) {
      return TextStyle(
        fontSize: size * scale,
        fontWeight: weight,
        letterSpacing: tracking,
        height: height,
        color: color ?? primary,
      );
    }

    return TextTheme(
      // Hero numerals and onboarding statements.
      displayLarge: s(46, FontWeight.w800, tracking: -1.6, height: 1.05),
      displayMedium: s(38, FontWeight.w800, tracking: -1.2, height: 1.08),
      displaySmall: s(30, FontWeight.w700, tracking: -0.8, height: 1.14),

      headlineLarge: s(26, FontWeight.w700, tracking: -0.6, height: 1.2),
      headlineMedium: s(22, FontWeight.w700, tracking: -0.4, height: 1.24),
      headlineSmall: s(19, FontWeight.w700, tracking: -0.2, height: 1.28),

      titleLarge: s(17, FontWeight.w600, tracking: -0.1, height: 1.3),
      titleMedium: s(15, FontWeight.w600, height: 1.34),
      titleSmall: s(13.5, FontWeight.w600, height: 1.36),

      bodyLarge: s(15.5, FontWeight.w400, height: 1.5, color: primary),
      bodyMedium: s(14, FontWeight.w400, height: 1.5, color: secondary),
      bodySmall: s(12.5, FontWeight.w400, height: 1.45, color: secondary),

      labelLarge: s(14, FontWeight.w600, tracking: 0.1),
      labelMedium: s(12, FontWeight.w600, tracking: 0.3, color: secondary),
      // Section eyebrows — uppercase, widely tracked.
      labelSmall: s(10.5, FontWeight.w700, tracking: 1.1, color: secondary),
    );
  }
}
