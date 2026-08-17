import 'dart:math';

import 'package:flutter/material.dart';

/// Physics-driven confetti, painted directly — no package, no assets.
///
/// Used only for genuine milestones (finishing a focus session, a perfect
/// quiz, going Pro) so it keeps its meaning.
class ConfettiOverlay extends StatefulWidget {
  const ConfettiOverlay({
    super.key,
    required this.play,
    this.pieces = 60,
    this.duration = const Duration(milliseconds: 2600),
    this.colors,
    this.origin = const Alignment(0, -0.25),
  });

  final bool play;
  final int pieces;
  final Duration duration;
  final List<Color>? colors;
  final Alignment origin;

  @override
  State<ConfettiOverlay> createState() => _ConfettiOverlayState();
}

class _ConfettiOverlayState extends State<ConfettiOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  );

  List<_Piece> _pieces = <_Piece>[];

  @override
  void initState() {
    super.initState();
    if (widget.play) _start();
  }

  @override
  void didUpdateWidget(covariant ConfettiOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.play && !oldWidget.play) _start();
  }

  void _start() {
    final Random r = Random();
    final List<Color> palette = widget.colors ??
        <Color>[
          const Color(0xFF7C5CFF),
          const Color(0xFF4D7CFE),
          const Color(0xFF22D3EE),
          const Color(0xFF34D399),
          const Color(0xFFFBBF24),
          const Color(0xFFFB7185),
        ];

    _pieces = List<_Piece>.generate(widget.pieces, (int i) {
      // Launch in a fan shape, biased upward.
      final double angle = -pi / 2 + (r.nextDouble() - 0.5) * pi * 0.95;
      final double speed = 0.55 + r.nextDouble() * 0.85;
      return _Piece(
        vx: cos(angle) * speed,
        vy: sin(angle) * speed,
        color: palette[r.nextInt(palette.length)],
        size: 5 + r.nextDouble() * 7,
        spin: (r.nextDouble() - 0.5) * 10,
        rotation: r.nextDouble() * pi,
        delay: r.nextDouble() * 0.18,
        rectangular: r.nextBool(),
      );
    });

    _controller
      ..reset()
      ..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (BuildContext context, Widget? _) {
            if (_controller.isDismissed || _pieces.isEmpty) {
              return const SizedBox.expand();
            }
            return CustomPaint(
              size: Size.infinite,
              painter: _ConfettiPainter(
                pieces: _pieces,
                t: _controller.value,
                origin: widget.origin,
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Piece {
  const _Piece({
    required this.vx,
    required this.vy,
    required this.color,
    required this.size,
    required this.spin,
    required this.rotation,
    required this.delay,
    required this.rectangular,
  });

  final double vx;
  final double vy;
  final Color color;
  final double size;
  final double spin;
  final double rotation;
  final double delay;
  final bool rectangular;
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter({
    required this.pieces,
    required this.t,
    required this.origin,
  });

  final List<_Piece> pieces;
  final double t;
  final Alignment origin;

  static const double _gravity = 1.65;
  static const double _drag = 0.86;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset start = Offset(
      size.width / 2 * (1 + origin.x),
      size.height / 2 * (1 + origin.y),
    );
    final double scale = size.height * 0.62;
    final Paint paint = Paint();

    for (final _Piece p in pieces) {
      final double local = ((t - p.delay) / (1 - p.delay)).clamp(0.0, 1.0);
      if (local <= 0) continue;

      // Simple integrated ballistic path with drag.
      final double damped = (1 - pow(_drag, local * 10).toDouble()) / (1 - _drag) / 10;
      final double x = start.dx + p.vx * damped * scale;
      final double y = start.dy +
          (p.vy * damped + _gravity * local * local * 0.5) * scale;

      if (y > size.height + 40) continue;

      // Fade out over the last third.
      final double opacity = local < 0.7 ? 1.0 : (1 - (local - 0.7) / 0.3);
      paint.color = p.color.withOpacity(opacity.clamp(0.0, 1.0));

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(p.rotation + p.spin * local);
      if (p.rectangular) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset.zero,
              width: p.size,
              height: p.size * 0.55,
            ),
            const Radius.circular(1.5),
          ),
          paint,
        );
      } else {
        canvas.drawCircle(Offset.zero, p.size * 0.36, paint);
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter old) => old.t != t;
}
