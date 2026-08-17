import 'package:flutter/material.dart';

import '../core/services/haptics.dart';
import '../core/theme/app_palette.dart';
import '../core/theme/app_spacing.dart';
import 'gradient_background.dart';

/// Standard page chrome: gradient backdrop, safe area, a lightweight header,
/// and a responsive content column that stops widening on tablets.
class AppScaffold extends StatelessWidget {
  const AppScaffold({
    super.key,
    required this.child,
    this.title,
    this.subtitle,
    this.leading,
    this.actions,
    this.showParticles = false,
    this.intensity = 1.0,
    this.padded = true,
    this.bottomInset = 0,
    this.floating,
  });

  final Widget child;
  final String? title;
  final String? subtitle;
  final Widget? leading;
  final List<Widget>? actions;
  final bool showParticles;
  final double intensity;
  final bool padded;

  /// Extra bottom padding, typically the height of the floating nav bar.
  final double bottomInset;

  final Widget? floating;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final double gutter = AppSpacing.gutter(context);

    return Scaffold(
      backgroundColor: p.background,
      body: GradientBackground(
        showParticles: showParticles,
        intensity: intensity,
        child: SafeArea(
          bottom: false,
          child: Stack(
            children: <Widget>[
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  if (title != null || leading != null || actions != null)
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        gutter,
                        AppSpacing.sm,
                        gutter,
                        AppSpacing.sm,
                      ),
                      child: Row(
                        children: <Widget>[
                          if (leading != null) ...<Widget>[
                            leading!,
                            const Gap.h(AppSpacing.sm),
                          ],
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                if (title != null)
                                  Text(
                                    title!,
                                    style: Theme.of(context)
                                        .textTheme
                                        .headlineSmall
                                        ?.copyWith(color: p.textPrimary),
                                  ),
                                if (subtitle != null) ...<Widget>[
                                  const Gap(2),
                                  Text(
                                    subtitle!,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(color: p.textSecondary),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          if (actions != null) ...actions!,
                        ],
                      ),
                    ),
                  Expanded(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxWidth: AppSpacing.maxContentWidth,
                        ),
                        child: padded
                            ? Padding(
                                padding: EdgeInsets.only(
                                  left: gutter,
                                  right: gutter,
                                  bottom: bottomInset,
                                ),
                                child: child,
                              )
                            : child,
                      ),
                    ),
                  ),
                ],
              ),
              if (floating != null)
                Positioned(left: 0, right: 0, bottom: 0, child: floating!),
            ],
          ),
        ),
      ),
    );
  }
}

/// Circular icon button used for back/close/settings in headers.
class CircleIconButton extends StatelessWidget {
  const CircleIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.tooltip,
    this.size = 42,
    this.color,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;

    final Widget button = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        Haptics.selection();
        onTap();
      },
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: p.surface,
          shape: BoxShape.circle,
          border: Border.all(color: p.border),
        ),
        child: Icon(icon, size: size * 0.45, color: color ?? p.textSecondary),
      ),
    );

    return tooltip == null
        ? button
        : Tooltip(message: tooltip!, child: button);
  }
}

/// Back button that also works as a close button on full-screen flows.
class BackCircleButton extends StatelessWidget {
  const BackCircleButton({super.key, this.icon = Icons.arrow_back_rounded});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return CircleIconButton(
      icon: icon,
      tooltip: 'Back',
      onTap: () => Navigator.of(context).maybePop(),
    );
  }
}
