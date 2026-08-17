import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme/app_palette.dart';
import '../core/theme/app_spacing.dart';

/// Animated streak indicator.
///
/// The flame breathes only while a streak is alive; at zero it goes grey and
/// still, which communicates the loss without a scolding message.
class StreakBadge extends StatefulWidget {
  const StreakBadge({
    super.key,
    required this.days,
    this.compact = false,
    this.onTap,
  });

  final int days;
  final bool compact;
  final VoidCallback? onTap;

  @override
  State<StreakBadge> createState() => _StreakBadgeState();
}

class _StreakBadgeState extends State<StreakBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  );

  @override
  void initState() {
    super.initState();
    if (widget.days > 0) _controller.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant StreakBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.days > 0 && !_controller.isAnimating) {
      _controller.repeat(reverse: true);
    } else if (widget.days == 0 && _controller.isAnimating) {
      _controller.stop();
      _controller.value = 0;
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
    final bool alive = widget.days > 0;

    // Colour ramps with streak length: amber -> orange -> rose.
    final Color flame = !alive
        ? p.textTertiary
        : widget.days >= 30
            ? const Color(0xFFFB7185)
            : widget.days >= 7
                ? const Color(0xFFFB923C)
                : const Color(0xFFFBBF24);

    return GestureDetector(
      onTap: widget.onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (BuildContext context, Widget? _) {
          final double pulse =
              alive ? math.sin(_controller.value * math.pi) : 0.0;

          return Container(
            padding: EdgeInsets.symmetric(
              horizontal: widget.compact ? 10 : 12,
              vertical: widget.compact ? 6 : 8,
            ),
            decoration: BoxDecoration(
              color: flame.withOpacity(alive ? 0.10 + pulse * 0.05 : 0.07),
              borderRadius: AppRadius.chip,
              border: Border.all(
                color: flame.withOpacity(alive ? 0.24 + pulse * 0.14 : 0.14),
              ),
              boxShadow: alive
                  ? <BoxShadow>[
                      BoxShadow(
                        color: flame.withOpacity(0.12 + pulse * 0.14),
                        blurRadius: 14 + pulse * 8,
                        spreadRadius: -4,
                      ),
                    ]
                  : null,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Transform.scale(
                  scale: 1 + pulse * 0.10,
                  child: Icon(
                    alive
                        ? Icons.local_fire_department_rounded
                        : Icons.local_fire_department_outlined,
                    size: widget.compact ? 15 : 18,
                    color: flame,
                  ),
                ),
                Gap.h(widget.compact ? 4 : 6),
                Text(
                  '${widget.days}',
                  style: TextStyle(
                    color: alive ? p.textPrimary : p.textTertiary,
                    fontSize: widget.compact ? 13 : 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (!widget.compact) ...<Widget>[
                  const Gap.h(4),
                  Text(
                    widget.days == 1 ? 'day' : 'days',
                    style: TextStyle(
                      color: p.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
