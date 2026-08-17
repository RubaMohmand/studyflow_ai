import 'package:flutter/material.dart';

import '../core/theme/app_spacing.dart';
import '../core/theme/app_typography.dart';

/// A number that counts up when it enters the screen or changes.
///
/// Tabular figures are forced so the width does not shimmer while the digits
/// roll — the single most common reason animated counters look cheap.
class AnimatedCounter extends StatelessWidget {
  const AnimatedCounter({
    super.key,
    required this.value,
    this.style,
    this.duration = AppDuration.counter,
    this.formatter,
    this.prefix = '',
    this.suffix = '',
    this.curve = AppCurves.emphasized,
  });

  final num value;
  final TextStyle? style;
  final Duration duration;
  final String Function(num value)? formatter;
  final String prefix;
  final String suffix;
  final Curve curve;

  @override
  Widget build(BuildContext context) {
    final TextStyle base =
        (style ?? Theme.of(context).textTheme.displayMedium ?? const TextStyle())
            .copyWith(fontFeatures: AppTypography.tabular);

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: value.toDouble()),
      duration: duration,
      curve: curve,
      builder: (BuildContext context, double v, Widget? _) {
        final String text = formatter != null
            ? formatter!(v)
            : v.round().toString();
        return Text('$prefix$text$suffix', style: base);
      },
    );
  }
}

/// Percentage variant — `78%` with the sign kept at a smaller optical weight.
class AnimatedPercent extends StatelessWidget {
  const AnimatedPercent({
    super.key,
    required this.value,
    this.style,
    this.symbolStyle,
    this.duration = AppDuration.counter,
  });

  /// 0..1
  final double value;
  final TextStyle? style;
  final TextStyle? symbolStyle;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final TextStyle base =
        (style ?? Theme.of(context).textTheme.displaySmall ?? const TextStyle())
            .copyWith(fontFeatures: AppTypography.tabular);

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: value.clamp(0.0, 1.0)),
      duration: duration,
      curve: AppCurves.emphasized,
      builder: (BuildContext context, double v, Widget? _) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('${(v * 100).round()}', style: base),
            Padding(
              padding: EdgeInsets.only(top: (base.fontSize ?? 24) * 0.16),
              child: Text(
                '%',
                style: symbolStyle ??
                    base.copyWith(
                      fontSize: (base.fontSize ?? 24) * 0.52,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ),
          ],
        );
      },
    );
  }
}
