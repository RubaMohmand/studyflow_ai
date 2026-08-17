import 'package:flutter/material.dart';

import '../core/theme/app_palette.dart';
import 'particle_field.dart';

/// The app's signature backdrop: a near-black base with two soft accent blooms
/// bleeding in from the corners.
///
/// Kept extremely low-contrast on purpose — it should register as depth, not
/// as a coloured background.
class GradientBackground extends StatelessWidget {
  const GradientBackground({
    super.key,
    required this.child,
    this.showParticles = false,
    this.intensity = 1.0,
    this.particleCount = 20,
  });

  final Widget child;
  final bool showParticles;

  /// 0 = flat background, 1 = default bloom, >1 for hero screens.
  final double intensity;

  final int particleCount;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final double i = intensity.clamp(0.0, 2.0);

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[p.background, p.backgroundAlt, p.background],
          stops: const <double>[0.0, 0.55, 1.0],
        ),
      ),
      child: Stack(
        children: <Widget>[
          // Top-left violet bloom.
          Positioned(
            top: -160,
            left: -120,
            child: _Bloom(
              color: p.accent.withOpacity((p.isDark ? 0.20 : 0.14) * i),
              size: 380,
            ),
          ),
          // Bottom-right indigo bloom, offset so the two never form a band.
          Positioned(
            bottom: -200,
            right: -140,
            child: _Bloom(
              color: p.accentAlt.withOpacity((p.isDark ? 0.16 : 0.11) * i),
              size: 420,
            ),
          ),
          if (showParticles)
            Positioned.fill(
              child: ParticleField(
                count: particleCount,
                color: p.accentSoft,
              ),
            ),
          Positioned.fill(child: child),
        ],
      ),
    );
  }
}

class _Bloom extends StatelessWidget {
  const _Bloom({required this.color, required this.size});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: <Color>[color, color.withOpacity(0)],
            stops: const <double>[0.0, 1.0],
          ),
        ),
      ),
    );
  }
}
