import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/services/haptics.dart';
import '../core/theme/app_palette.dart';
import '../core/theme/app_spacing.dart';

/// Circular checkbox whose tick is *drawn* rather than faded in.
///
/// The path animates in two segments (short leg then long leg), which is what
/// makes it read as a confident stroke instead of an icon appearing.
class AnimatedCheck extends StatefulWidget {
  const AnimatedCheck({
    super.key,
    required this.checked,
    this.onChanged,
    this.size = 28,
    this.color,
    this.duration = const Duration(milliseconds: 420),
  });

  final bool checked;
  final ValueChanged<bool>? onChanged;
  final double size;
  final Color? color;
  final Duration duration;

  @override
  State<AnimatedCheck> createState() => _AnimatedCheckState();
}

class _AnimatedCheckState extends State<AnimatedCheck>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
    value: widget.checked ? 1 : 0,
  );

  bool _pressed = false;

  @override
  void didUpdateWidget(covariant AnimatedCheck oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.checked != oldWidget.checked) {
      if (widget.checked) {
        _controller.forward();
      } else {
        _controller.reverse();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Color color = widget.color ?? p.success;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.onChanged == null
          ? null
          : (_) => setState(() => _pressed = true),
      onTapUp: widget.onChanged == null
          ? null
          : (_) => setState(() => _pressed = false),
      onTapCancel: widget.onChanged == null
          ? null
          : () => setState(() => _pressed = false),
      onTap: widget.onChanged == null
          ? null
          : () {
              Haptics.light();
              widget.onChanged!(!widget.checked);
            },
      child: Padding(
        // Enlarges the touch target to 48dp without changing the visual size.
        padding: EdgeInsets.all(math.max(0, (48 - widget.size) / 2)),
        child: AnimatedScale(
          scale: _pressed ? 0.88 : 1.0,
          duration: AppDuration.fast,
          curve: AppCurves.standard,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (BuildContext context, Widget? _) => CustomPaint(
              size: Size.square(widget.size),
              painter: _CheckPainter(
                progress: Curves.easeOutCubic.transform(_controller.value),
                color: color,
                ringColor: p.borderStrong,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CheckPainter extends CustomPainter {
  _CheckPainter({
    required this.progress,
    required this.color,
    required this.ringColor,
  });

  final double progress;
  final Color color;
  final Color ringColor;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double radius = size.width / 2 - 1.4;

    // Ring: neutral when empty, accent-filled when checked.
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..color = Color.lerp(ringColor, color, progress)!,
    );

    if (progress > 0) {
      canvas.drawCircle(
        center,
        radius * progress,
        Paint()..color = color.withOpacity(0.16 * progress),
      );
    }

    if (progress <= 0.01) return;

    // Tick geometry expressed in fractions of the box.
    final Offset a = Offset(size.width * 0.29, size.height * 0.52);
    final Offset b = Offset(size.width * 0.44, size.height * 0.67);
    final Offset c = Offset(size.width * 0.72, size.height * 0.35);

    final Paint stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.11
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color;

    // Segment one runs over the first 40% of the animation.
    final double leg1 = (progress / 0.4).clamp(0.0, 1.0);
    final Path path = Path()..moveTo(a.dx, a.dy);
    path.lineTo(a.dx + (b.dx - a.dx) * leg1, a.dy + (b.dy - a.dy) * leg1);

    if (progress > 0.4) {
      final double leg2 = ((progress - 0.4) / 0.6).clamp(0.0, 1.0);
      path.lineTo(b.dx + (c.dx - b.dx) * leg2, b.dy + (c.dy - b.dy) * leg2);
    }

    canvas.drawPath(path, stroke);
  }

  @override
  bool shouldRepaint(covariant _CheckPainter old) =>
      old.progress != progress || old.color != color;
}
