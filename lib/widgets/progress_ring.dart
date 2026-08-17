import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme/app_palette.dart';
import '../core/theme/app_spacing.dart';

/// Animated circular progress ring with a gradient sweep and a soft glow at
/// the leading edge.
///
/// Used at three scales: 40px (inline), 120px (dashboard hero) and 280px
/// (focus timer). The stroke, glow and cap all scale from [size].
class ProgressRing extends StatelessWidget {
  const ProgressRing({
    super.key,
    required this.value,
    this.size = 120,
    this.strokeWidth,
    this.gradientColors,
    this.trackColor,
    this.child,
    this.animate = true,
    this.duration = AppDuration.slow,
    this.showLeadingDot = true,
    this.startAngle = -math.pi / 2,
  });

  /// 0..1.
  final double value;

  final double size;
  final double? strokeWidth;
  final List<Color>? gradientColors;
  final Color? trackColor;
  final Widget? child;
  final bool animate;
  final Duration duration;
  final bool showLeadingDot;
  final double startAngle;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final double stroke = strokeWidth ?? (size * 0.085).clamp(4.0, 16.0);
    final List<Color> colors =
        gradientColors ?? <Color>[p.accent, p.accentAlt, p.accent];
    final double target = value.isNaN ? 0.0 : value.clamp(0.0, 1.0);

    Widget ring(double v) => CustomPaint(
          size: Size.square(size),
          painter: _RingPainter(
            value: v,
            strokeWidth: stroke,
            colors: colors,
            trackColor: trackColor ??
                (p.isDark
                    ? Colors.white.withOpacity(0.06)
                    : Colors.black.withOpacity(0.06)),
            showLeadingDot: showLeadingDot,
            startAngle: startAngle,
          ),
          child: child == null
              ? null
              : SizedBox.square(
                  dimension: size,
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.all(stroke + 6),
                      child: child,
                    ),
                  ),
                ),
        );

    if (!animate) return ring(target);

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: target),
      duration: duration,
      curve: AppCurves.emphasized,
      builder: (BuildContext context, double v, Widget? _) => ring(v),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.value,
    required this.strokeWidth,
    required this.colors,
    required this.trackColor,
    required this.showLeadingDot,
    required this.startAngle,
  });

  final double value;
  final double strokeWidth;
  final List<Color> colors;
  final Color trackColor;
  final bool showLeadingDot;
  final double startAngle;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double radius = (size.width - strokeWidth) / 2;
    final Rect rect = Rect.fromCircle(center: center, radius: radius);

    // Track
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..color = trackColor
        ..strokeCap = StrokeCap.round,
    );

    if (value <= 0) return;

    final double sweep = 2 * math.pi * value;

    // Glow underneath the arc — sells the "premium" feel without a shader.
    canvas.drawArc(
      rect,
      startAngle,
      sweep,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..color = colors.first.withOpacity(0.30)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, strokeWidth * 0.7),
    );

    canvas.drawArc(
      rect,
      startAngle,
      sweep,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..shader = SweepGradient(
          startAngle: startAngle,
          endAngle: startAngle + 2 * math.pi,
          colors: colors,
          transform: GradientRotation(startAngle),
        ).createShader(rect),
    );

    // Leading dot marks the current position on longer arcs.
    if (showLeadingDot && value > 0.02 && value < 0.999) {
      final double angle = startAngle + sweep;
      final Offset dot = Offset(
        center.dx + radius * math.cos(angle),
        center.dy + radius * math.sin(angle),
      );
      canvas
        ..drawCircle(
          dot,
          strokeWidth * 0.62,
          Paint()..color = colors.last.withOpacity(0.35)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, strokeWidth * 0.5),
        )
        ..drawCircle(dot, strokeWidth * 0.30, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) =>
      old.value != value ||
      old.strokeWidth != strokeWidth ||
      old.trackColor != trackColor;
}

/// Horizontal counterpart used for goals and subject completion.
class ProgressBarLine extends StatelessWidget {
  const ProgressBarLine({
    super.key,
    required this.value,
    this.height = 8,
    this.colors,
    this.trackColor,
    this.animate = true,
    this.duration = AppDuration.slow,
  });

  final double value;
  final double height;
  final List<Color>? colors;
  final Color? trackColor;
  final bool animate;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final List<Color> c = colors ?? <Color>[p.accent, p.accentAlt];
    final double target = value.isNaN ? 0.0 : value.clamp(0.0, 1.0);

    Widget bar(double v) => ClipRRect(
          borderRadius: BorderRadius.circular(height),
          child: Stack(
            children: <Widget>[
              Container(
                height: height,
                color: trackColor ??
                    (p.isDark
                        ? Colors.white.withOpacity(0.07)
                        : Colors.black.withOpacity(0.06)),
              ),
              FractionallySizedBox(
                widthFactor: v,
                child: Container(
                  height: height,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: c),
                    borderRadius: BorderRadius.circular(height),
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: c.first.withOpacity(0.45),
                        blurRadius: 10,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );

    if (!animate) return bar(target);

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: target),
      duration: duration,
      curve: AppCurves.emphasized,
      builder: (BuildContext context, double v, Widget? _) => bar(v),
    );
  }
}
