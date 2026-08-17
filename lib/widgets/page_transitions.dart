import 'package:flutter/material.dart';

import '../core/theme/app_spacing.dart';

/// Named route builders so transitions stay consistent and intentional.
class AppRoutes {
  const AppRoutes._();

  /// Standard push: fade + small rise. Matches the theme's default so pushes
  /// look identical whether they go through Navigator.push or this helper.
  static Route<T> fadeUp<T>(Widget page, {Duration? duration}) {
    return PageRouteBuilder<T>(
      transitionDuration: duration ?? const Duration(milliseconds: 340),
      reverseTransitionDuration: const Duration(milliseconds: 260),
      pageBuilder: (_, __, ___) => page,
      transitionsBuilder: (
        BuildContext context,
        Animation<double> animation,
        Animation<double> secondary,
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
              begin: const Offset(0, 0.04),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  /// Full-screen immersive flows (focus timer, generation, paywall): scale up
  /// from slightly small so the new surface feels like it comes forward.
  static Route<T> zoom<T>(Widget page) {
    return PageRouteBuilder<T>(
      transitionDuration: const Duration(milliseconds: 420),
      reverseTransitionDuration: const Duration(milliseconds: 300),
      opaque: true,
      pageBuilder: (_, __, ___) => page,
      transitionsBuilder: (
        BuildContext context,
        Animation<double> animation,
        Animation<double> secondary,
        Widget child,
      ) {
        final Animation<double> curved = CurvedAnimation(
          parent: animation,
          curve: AppCurves.emphasized,
          reverseCurve: AppCurves.exit,
        );
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.94, end: 1).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  /// Pure cross-fade, used for splash -> onboarding/home where any movement
  /// would look like a glitch.
  static Route<T> fade<T>(Widget page, {Duration? duration}) {
    return PageRouteBuilder<T>(
      transitionDuration: duration ?? const Duration(milliseconds: 500),
      pageBuilder: (_, __, ___) => page,
      transitionsBuilder: (_, Animation<double> animation, __, Widget child) =>
          FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: Curves.easeInOut),
        child: child,
      ),
    );
  }
}
