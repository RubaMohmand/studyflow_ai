import 'package:flutter/material.dart';

import '../core/theme/app_spacing.dart';

/// Staggered entry animation for dashboard cards and list items.
///
/// One controller per item is acceptable here because the counts are small
/// (under ~12 per screen) and each disposes as soon as its screen leaves.
class FadeSlideIn extends StatefulWidget {
  const FadeSlideIn({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.duration = AppDuration.slow,
    this.offset = 22,
    this.scaleFrom = 1.0,
    this.enabled = true,
  });

  /// Convenience for lists: index-based stagger with a sane cap so long lists
  /// do not take forever to appear.
  factory FadeSlideIn.staggered({
    Key? key,
    required int index,
    required Widget child,
    int stepMs = 55,
    int maxDelayMs = 420,
    double offset = 22,
  }) {
    final int ms = (index * stepMs).clamp(0, maxDelayMs);
    return FadeSlideIn(
      key: key,
      delay: Duration(milliseconds: ms),
      offset: offset,
      child: child,
    );
  }

  final Widget child;
  final Duration delay;
  final Duration duration;
  final double offset;
  final double scaleFrom;
  final bool enabled;

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  );

  late final Animation<double> _curved = CurvedAnimation(
    parent: _controller,
    curve: AppCurves.emphasized,
  );

  @override
  void initState() {
    super.initState();
    if (!widget.enabled) {
      _controller.value = 1;
      return;
    }
    if (widget.delay == Duration.zero) {
      _controller.forward();
    } else {
      Future<void>.delayed(widget.delay, () {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _curved,
      builder: (BuildContext context, Widget? child) {
        final double t = _curved.value;
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, widget.offset * (1 - t)),
            child: widget.scaleFrom == 1.0
                ? child
                : Transform.scale(
                    scale: widget.scaleFrom + (1 - widget.scaleFrom) * t,
                    child: child,
                  ),
          ),
        );
      },
      child: widget.child,
    );
  }
}

/// Cross-fade + slight vertical shift, used when a card swaps its content
/// (e.g. task -> completed state, quiz question -> explanation).
class SwapTransition extends StatelessWidget {
  const SwapTransition({
    super.key,
    required this.child,
    this.duration = AppDuration.medium,
    this.axis = Axis.vertical,
  });

  final Widget child;
  final Duration duration;
  final Axis axis;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: duration,
      switchInCurve: AppCurves.emphasized,
      switchOutCurve: AppCurves.exit,
      transitionBuilder: (Widget child, Animation<double> animation) {
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: axis == Axis.vertical
                  ? const Offset(0, 0.06)
                  : const Offset(0.06, 0),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        );
      },
      layoutBuilder: (Widget? current, List<Widget> previous) => Stack(
        alignment: Alignment.topCenter,
        children: <Widget>[...previous, if (current != null) current],
      ),
      child: child,
    );
  }
}
