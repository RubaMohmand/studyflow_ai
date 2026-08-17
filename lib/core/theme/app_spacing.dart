import 'package:flutter/widgets.dart';

/// 4pt-based spacing scale.
class AppSpacing {
  const AppSpacing._();

  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 44;

  /// Horizontal page gutter. Scales up a little on tablets/foldables.
  static double gutter(BuildContext context) {
    final double w = MediaQuery.of(context).size.width;
    if (w >= 720) return 32;
    if (w >= 400) return 20;
    return 16;
  }

  /// Content never stretches edge-to-edge on large screens.
  static const double maxContentWidth = 620;
}

class AppRadius {
  const AppRadius._();

  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 26;
  static const double xxl = 34;
  static const double pill = 999;

  static const BorderRadius card = BorderRadius.all(Radius.circular(xl));
  static const BorderRadius inner = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius chip = BorderRadius.all(Radius.circular(pill));
}

class AppDuration {
  const AppDuration._();

  /// Micro-interactions: press states, checkbox ticks.
  static const Duration fast = Duration(milliseconds: 160);

  /// Standard UI motion: card entry, tab swap.
  static const Duration medium = Duration(milliseconds: 320);

  /// Deliberate motion: ring fills, counters, page transitions.
  static const Duration slow = Duration(milliseconds: 620);

  static const Duration counter = Duration(milliseconds: 900);
}

class AppCurves {
  const AppCurves._();

  /// Primary easing — quick out, soft settle. Never bouncy enough to distract.
  static const Curve standard = Cubic(0.2, 0.8, 0.2, 1);
  static const Curve emphasized = Cubic(0.16, 1, 0.3, 1);
  static const Curve exit = Cubic(0.4, 0, 1, 1);
}

/// Tiny helper so layout code reads as vertical rhythm rather than SizedBoxes.
class Gap extends StatelessWidget {
  const Gap(this.size, {super.key}) : _horizontal = false;

  const Gap.h(this.size, {super.key}) : _horizontal = true;

  final double size;
  final bool _horizontal;

  @override
  Widget build(BuildContext context) => _horizontal
      ? SizedBox(width: size)
      : SizedBox(height: size);
}
