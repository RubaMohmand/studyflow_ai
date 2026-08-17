import 'package:flutter/material.dart';

import '../core/services/haptics.dart';
import '../core/theme/app_palette.dart';
import '../core/theme/app_spacing.dart';

enum ButtonVariant { primary, secondary, ghost, danger }
enum ButtonSize { small, medium, large }

/// The app's button. Gradient fill for primary actions, a press-scale
/// micro-interaction, haptics, and an inline loading state that keeps the
/// button's width stable so the layout never jumps.
class PrimaryButton extends StatefulWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.trailingIcon,
    this.variant = ButtonVariant.primary,
    this.size = ButtonSize.large,
    this.loading = false,
    this.expand = true,
    this.accent,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final IconData? trailingIcon;
  final ButtonVariant variant;
  final ButtonSize size;
  final bool loading;
  final bool expand;
  final Color? accent;

  @override
  State<PrimaryButton> createState() => _PrimaryButtonState();
}

class _PrimaryButtonState extends State<PrimaryButton> {
  bool _pressed = false;

  bool get _enabled => widget.onPressed != null && !widget.loading;

  double get _height => switch (widget.size) {
        ButtonSize.small => 40,
        ButtonSize.medium => 48,
        ButtonSize.large => 56,
      };

  double get _fontSize => switch (widget.size) {
        ButtonSize.small => 13.5,
        ButtonSize.medium => 15,
        ButtonSize.large => 16,
      };

  EdgeInsets get _padding => switch (widget.size) {
        ButtonSize.small => const EdgeInsets.symmetric(horizontal: 14),
        ButtonSize.medium => const EdgeInsets.symmetric(horizontal: 18),
        ButtonSize.large => const EdgeInsets.symmetric(horizontal: 24),
      };

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;

    final Color foreground = switch (widget.variant) {
      ButtonVariant.primary => Colors.white,
      ButtonVariant.secondary => p.textPrimary,
      ButtonVariant.ghost => widget.accent ?? p.accentSoft,
      ButtonVariant.danger => p.danger,
    };

    final Gradient? gradient = widget.variant == ButtonVariant.primary
        ? (widget.accent != null
            ? LinearGradient(
                colors: <Color>[
                  widget.accent!,
                  Color.lerp(widget.accent!, p.accentAlt, 0.6)!,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : p.accentGradient)
        : null;

    final Color? fill = switch (widget.variant) {
      ButtonVariant.primary => null,
      ButtonVariant.secondary => p.surfaceAlt,
      ButtonVariant.ghost => Colors.transparent,
      ButtonVariant.danger => p.danger.withOpacity(0.10),
    };

    final Border? border = switch (widget.variant) {
      ButtonVariant.secondary => Border.all(color: p.borderStrong),
      ButtonVariant.danger => Border.all(color: p.danger.withOpacity(0.30)),
      _ => null,
    };

    final Widget content = widget.loading
        ? SizedBox(
            height: _fontSize + 4,
            width: _fontSize + 4,
            child: CircularProgressIndicator(
              strokeWidth: 2.2,
              valueColor: AlwaysStoppedAnimation<Color>(foreground),
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              if (widget.icon != null) ...<Widget>[
                Icon(widget.icon, size: _fontSize + 4, color: foreground),
                const Gap.h(8),
              ],
              Flexible(
                child: Text(
                  widget.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: foreground,
                    fontSize: _fontSize,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.1,
                  ),
                ),
              ),
              if (widget.trailingIcon != null) ...<Widget>[
                const Gap.h(8),
                Icon(widget.trailingIcon, size: _fontSize + 4, color: foreground),
              ],
            ],
          );

    final Widget button = AnimatedOpacity(
      duration: AppDuration.fast,
      opacity: _enabled ? 1 : 0.45,
      child: AnimatedScale(
        scale: _pressed && _enabled ? 0.965 : 1.0,
        duration: AppDuration.fast,
        curve: AppCurves.standard,
        child: AnimatedContainer(
          duration: AppDuration.fast,
          height: _height,
          padding: _padding,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: fill,
            gradient: gradient,
            borderRadius: BorderRadius.circular(
              widget.size == ButtonSize.small ? AppRadius.sm : AppRadius.md,
            ),
            border: border,
            boxShadow: widget.variant == ButtonVariant.primary && _enabled
                ? <BoxShadow>[
                    BoxShadow(
                      color: (widget.accent ?? p.accent)
                          .withOpacity(_pressed ? 0.22 : 0.38),
                      blurRadius: _pressed ? 12 : 24,
                      offset: Offset(0, _pressed ? 4 : 10),
                      spreadRadius: -6,
                    ),
                  ]
                : null,
          ),
          child: content,
        ),
      ),
    );

    return Semantics(
      button: true,
      enabled: _enabled,
      label: widget.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: _enabled ? (_) => setState(() => _pressed = true) : null,
        onTapUp: _enabled ? (_) => setState(() => _pressed = false) : null,
        onTapCancel: _enabled ? () => setState(() => _pressed = false) : null,
        onTap: _enabled
            ? () {
                Haptics.light();
                widget.onPressed!();
              }
            : null,
        child: widget.expand
            ? SizedBox(width: double.infinity, child: button)
            : button,
      ),
    );
  }
}
