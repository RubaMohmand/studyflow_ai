import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_palette.dart';
import 'app_spacing.dart';
import 'app_typography.dart';

/// Builds the two ThemeData objects from a single [AppPalette] source.
class AppTheme {
  const AppTheme._();

  static ThemeData dark({double textScale = 1.0}) =>
      _build(AppPalette.dark, Brightness.dark, textScale);

  static ThemeData light({double textScale = 1.0}) =>
      _build(AppPalette.light, Brightness.light, textScale);

  static ThemeData _build(
    AppPalette p,
    Brightness brightness,
    double textScale,
  ) {
    final TextTheme textTheme = AppTypography.build(
      primary: p.textPrimary,
      secondary: p.textSecondary,
      scale: textScale,
    );

    final ColorScheme scheme = ColorScheme(
      brightness: brightness,
      primary: p.accent,
      onPrimary: Colors.white,
      secondary: p.accentAlt,
      onSecondary: Colors.white,
      error: p.danger,
      onError: Colors.white,
      surface: p.surface,
      onSurface: p.textPrimary,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: p.background,
      canvasColor: p.background,
      textTheme: textTheme,
      primaryColor: p.accent,
      splashColor: p.accent.withOpacity(0.10),
      highlightColor: p.accent.withOpacity(0.06),
      dividerColor: p.border,
      extensions: <ThemeExtension<dynamic>>[p],
      visualDensity: VisualDensity.standard,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(color: p.textPrimary),
        titleTextStyle: textTheme.headlineSmall,
        systemOverlayStyle: brightness == Brightness.dark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
      ),
      iconTheme: IconThemeData(color: p.textSecondary, size: 22),
      dividerTheme: DividerThemeData(color: p.border, thickness: 1, space: 1),
      sliderTheme: SliderThemeData(
        trackHeight: 6,
        activeTrackColor: p.accent,
        inactiveTrackColor: p.isDark
            ? Colors.white.withOpacity(0.08)
            : Colors.black.withOpacity(0.07),
        thumbColor: Colors.white,
        overlayColor: p.accent.withOpacity(0.14),
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 11),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 22),
        trackShape: const RoundedRectSliderTrackShape(),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (Set<WidgetState> s) => Colors.white,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (Set<WidgetState> s) => s.contains(WidgetState.selected)
              ? p.accent
              : (p.isDark
                  ? Colors.white.withOpacity(0.12)
                  : Colors.black.withOpacity(0.10)),
        ),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.surfaceAlt,
        hintStyle: textTheme.bodyLarge?.copyWith(color: p.textTertiary),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        border: OutlineInputBorder(
          borderRadius: AppRadius.inner,
          borderSide: BorderSide(color: p.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadius.inner,
          borderSide: BorderSide(color: p.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadius.inner,
          borderSide: BorderSide(color: p.accent, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: AppRadius.inner,
          borderSide: BorderSide(color: p.danger),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.xxl),
          ),
        ),
      ),
      // NOTE: `dialogTheme` is intentionally not set here — its type changed
      // between Flutter releases (DialogTheme -> DialogThemeData), and the app
      // uses custom bottom sheets rather than Material dialogs anyway.
      snackBarTheme: SnackBarThemeData(
        backgroundColor: p.surfaceHigh,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: p.textPrimary),
        behavior: SnackBarBehavior.floating,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.inner),
        insetPadding: const EdgeInsets.all(AppSpacing.md),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        headerBackgroundColor: p.accent,
        headerForegroundColor: Colors.white,
        todayForegroundColor: WidgetStateProperty.all(p.accent),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.card),
      ),
      // CupertinoPageTransitionsBuilder lives in flutter/cupertino.dart rather
      // than material.dart, and this is an Android-first app — the custom
      // fade-up builder is used on every platform so route motion is identical
      // to the AppRoutes helpers.
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: <TargetPlatform, PageTransitionsBuilder>{
          TargetPlatform.android: _FadeUpTransitionBuilder(),
          TargetPlatform.iOS: _FadeUpTransitionBuilder(),
        },
      ),
    );
  }
}

/// Default route transition: a short fade combined with a small upward slide.
/// Fast enough to feel instant, smooth enough to feel designed.
class _FadeUpTransitionBuilder extends PageTransitionsBuilder {
  const _FadeUpTransitionBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final Animation<double> curved = CurvedAnimation(
      parent: animation,
      curve: AppCurves.emphasized,
      reverseCurve: AppCurves.exit,
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.035),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }
}
