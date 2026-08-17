import 'dart:math';

import 'package:flutter/material.dart';

/// Subtle drifting particles used behind hero surfaces (splash, onboarding,
/// generation, paywall).
///
/// Deliberately cheap: a small fixed particle count, one repeating controller,
/// and a single CustomPainter with no per-frame allocations beyond the paint.
/// It reads as atmosphere, never as decoration competing with the content.
class ParticleField extends StatefulWidget {
  const ParticleField({
    super.key,
    this.count = 22,
    this.color,
    this.maxRadius = 2.4,
    this.speed = 1.0,
    this.seed = 7,
  });

  final int count;
  final Color? color;
  final double maxRadius;
  final double speed;
  final int seed;

  @override
  State<ParticleField> createState() => _ParticleFieldState();
}

class _ParticleFieldState extends State<ParticleField>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final List<_Particle> _particles;

  @override
  void initState() {
    super.initState();
    final Random random = Random(widget.seed);
    _particles = List<_Particle>.generate(
      widget.count,
      (int i) => _Particle(
        x: random.nextDouble(),
        y: random.nextDouble(),
        radius: 0.6 + random.nextDouble() * widget.maxRadius,
        // Mostly upward drift with a slight lateral wander.
        driftY: -(0.02 + random.nextDouble() * 0.06) * widget.speed,
        driftX: (random.nextDouble() - 0.5) * 0.03 * widget.speed,
        phase: random.nextDouble(),
        opacity: 0.18 + random.nextDouble() * 0.5,
      ),
    );

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 24),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Color color =
        widget.color ?? Theme.of(context).colorScheme.primary;

    return IgnorePointer(
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (BuildContext context, Widget? child) {
            return CustomPaint(
              painter: _ParticlePainter(
                particles: _particles,
                progress: _controller.value,
                color: color,
              ),
              size: Size.infinite,
            );
          },
        ),
      ),
    );
  }
}

class _Particle {
  const _Particle({
    required this.x,
    required this.y,
    required this.radius,
    required this.driftX,
    required this.driftY,
    required this.phase,
    required this.opacity,
  });

  final double x;
  final double y;
  final double radius;
  final double driftX;
  final double driftY;
  final double phase;
  final double opacity;
}

class _ParticlePainter extends CustomPainter {
  _ParticlePainter({
    required this.particles,
    required this.progress,
    required this.color,
  });

  final List<_Particle> particles;
  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()..style = PaintingStyle.fill;

    for (final _Particle p in particles) {
      final double t = (progress + p.phase) % 1.0;

      // Wrap positions into 0..1 so particles loop seamlessly.
      final double dy = (p.y + p.driftY * t * 24) % 1.0;
      final double dx =
          (p.x + p.driftX * t * 24 + sin((t + p.phase) * pi * 2) * 0.012) % 1.0;

      // Fade in and out across the loop — no popping at the wrap point.
      final double fade = sin(t * pi).clamp(0.0, 1.0);

      paint.color = color.withOpacity(p.opacity * fade * 0.9);
      canvas.drawCircle(
        Offset(dx * size.width, (dy < 0 ? dy + 1 : dy) * size.height),
        p.radius,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ParticlePainter old) =>
      old.progress != progress || old.color != color;
}
