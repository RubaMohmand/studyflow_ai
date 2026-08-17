import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../core/services/haptics.dart';
import '../core/theme/app_palette.dart';
import '../core/theme/app_spacing.dart';

/// The app's primary surface.
///
/// Two modes:
///  * solid (default) — the #15151D card used for most content.
///  * glass — a blurred, gradient-bordered surface for hero and overlay cards.
///
/// Blur is expensive, so it is opt-in and used sparingly; that is also the
/// "minimal glassmorphism" the design direction asks for.
class GlassCard extends StatefulWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.margin,
    this.borderRadius = AppRadius.card,
    this.glass = false,
    this.gradient,
    this.accent,
    this.onTap,
    this.onLongPress,
    this.showBorder = true,
    this.elevated = true,
    this.width,
    this.height,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final BorderRadius borderRadius;

  /// Enables the backdrop blur + translucent fill.
  final bool glass;

  /// Overrides the fill entirely (used for hero and premium cards).
  final Gradient? gradient;

  /// Tints the border and shadow toward a subject/accent colour.
  final Color? accent;

  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool showBorder;
  final bool elevated;
  final double? width;
  final double? height;

  @override
  State<GlassCard> createState() => _GlassCardState();
}

class _GlassCardState extends State<GlassCard> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (widget.onTap == null && widget.onLongPress == null) return;
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Color accent = widget.accent ?? p.accent;

    Widget surface = AnimatedContainer(
      duration: AppDuration.fast,
      curve: AppCurves.standard,
      width: widget.width,
      height: widget.height,
      padding: widget.padding,
      decoration: BoxDecoration(
        color: widget.gradient != null
            ? null
            : (widget.glass
                ? (p.isDark
                    ? Colors.white.withOpacity(0.045)
                    : Colors.white.withOpacity(0.72))
                : p.surface),
        gradient: widget.gradient,
        borderRadius: widget.borderRadius,
        border: widget.showBorder
            ? Border.all(
                color: _pressed
                    ? accent.withOpacity(0.42)
                    : (widget.accent != null
                        ? accent.withOpacity(0.22)
                        : p.border),
                width: 1,
              )
            : null,
        boxShadow: widget.elevated
            ? <BoxShadow>[
                BoxShadow(
                  color: p.shadow,
                  blurRadius: _pressed ? 14 : 26,
                  offset: Offset(0, _pressed ? 6 : 12),
                  spreadRadius: -10,
                ),
              ]
            : null,
      ),
      child: widget.child,
    );

    if (widget.glass) {
      surface = ClipRRect(
        borderRadius: widget.borderRadius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: surface,
        ),
      );
    }

    if (widget.onTap == null && widget.onLongPress == null) {
      return widget.margin == null
          ? surface
          : Padding(padding: widget.margin!, child: surface);
    }

    final Widget interactive = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _setPressed(true),
      onTapUp: (_) => _setPressed(false),
      onTapCancel: () => _setPressed(false),
      onTap: () {
        Haptics.selection();
        widget.onTap?.call();
      },
      onLongPress: widget.onLongPress == null
          ? null
          : () {
              Haptics.medium();
              widget.onLongPress!.call();
            },
      child: AnimatedScale(
        scale: _pressed ? 0.982 : 1.0,
        duration: AppDuration.fast,
        curve: AppCurves.standard,
        child: surface,
      ),
    );

    return widget.margin == null
        ? interactive
        : Padding(padding: widget.margin!, child: interactive);
  }
}
