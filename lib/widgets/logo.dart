import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme/app_palette.dart';

/// The StudyFlow mark: an open progress ring with a leading node, drawn rather
/// than shipped as an asset so it scales cleanly and inherits the palette.
class StudyFlowLogo extends StatelessWidget {
  const StudyFlowLogo({
    super.key,
    this.size = 96,
    this.progress = 0.72,
    this.glow = true,
  });

  final double size;

  /// How much of the ring is drawn — animated on the splash screen.
  final double progress;

  final bool glow;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _LogoPainter(
          start: p.accent,
          end: p.accentAlt,
          progress: progress.clamp(0.0, 1.0),
          glow: glow,
        ),
      ),
    );
  }
}

class _LogoPainter extends CustomPainter {
  _LogoPainter({
    required this.start,
    required this.end,
    required this.progress,
    required this.glow,
  });

  final Color start;
  final Color end;
  final double progress;
  final bool glow;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double stroke = size.width * 0.115;
    final double radius = size.width / 2 - stroke / 2 - size.width * 0.04;
    final Rect rect = Rect.fromCircle(center: center, radius: radius);

    const double startAngle = -math.pi / 2;
    // The mark is an open ring — it never closes, which is the "flow" idea.
    final double sweep = 2 * math.pi * 0.82 * progress;

    if (glow) {
      canvas.drawArc(
        rect,
        startAngle,
        sweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round
          ..color = start.withOpacity(0.45)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, stroke * 0.9),
      );
    }

    canvas.drawArc(
      rect,
      startAngle,
      sweep,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..shader = SweepGradient(
          startAngle: startAngle,
          endAngle: startAngle + 2 * math.pi,
          colors: <Color>[start, end, start],
          transform: const GradientRotation(-math.pi / 2),
        ).createShader(rect),
    );

    // Inner node — the "you are here" dot.
    if (progress > 0.15) {
      final double dotRadius = size.width * 0.115;
      canvas
        ..drawCircle(
          center,
          dotRadius * 1.7,
          Paint()
            ..color = end.withOpacity(0.30 * progress)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, dotRadius),
        )
        ..drawCircle(
          center,
          dotRadius * progress,
          Paint()
            ..shader = LinearGradient(
              colors: <Color>[start, end],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ).createShader(
              Rect.fromCircle(center: center, radius: dotRadius),
            ),
        );
    }
  }

  @override
  bool shouldRepaint(covariant _LogoPainter old) =>
      old.progress != progress || old.start != start || old.end != end;
}

/// Wordmark used next to the logo in headers and on the paywall.
class StudyFlowWordmark extends StatelessWidget {
  const StudyFlowWordmark({super.key, this.fontSize = 22});

  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return RichText(
      text: TextSpan(
        children: <InlineSpan>[
          TextSpan(
            text: 'Study',
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.8,
              color: p.textPrimary,
            ),
          ),
          TextSpan(
            text: 'Flow',
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.8,
              foreground: Paint()
                ..shader = LinearGradient(
                  colors: <Color>[p.accent, p.accentAlt],
                ).createShader(
                  Rect.fromLTWH(0, 0, fontSize * 2.6, fontSize),
                ),
            ),
          ),
        ],
      ),
    );
  }
}
