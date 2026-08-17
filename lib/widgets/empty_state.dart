import 'package:flutter/material.dart';

import '../core/theme/app_palette.dart';
import '../core/theme/app_spacing.dart';
import 'entrance.dart';
import 'primary_button.dart';

/// Empty states are a first-class screen here, not a fallback: a gradient
/// glyph, a clear sentence about what is missing, and exactly one action.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.secondaryLabel,
    this.onSecondary,
    this.accent,
    this.compact = false,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;
  final Color? accent;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Color color = accent ?? p.accent;

    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: AppSpacing.xl,
          vertical: compact ? AppSpacing.lg : AppSpacing.xxl,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              FadeSlideIn(
                scaleFrom: 0.86,
                child: Container(
                  width: compact ? 72 : 96,
                  height: compact ? 72 : 96,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: <Color>[
                        color.withOpacity(0.22),
                        color.withOpacity(0.06),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    border: Border.all(color: color.withOpacity(0.22)),
                  ),
                  child: Icon(
                    icon,
                    size: compact ? 30 : 40,
                    color: color,
                  ),
                ),
              ),
              Gap(compact ? AppSpacing.md : AppSpacing.lg),
              FadeSlideIn(
                delay: const Duration(milliseconds: 70),
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: (compact
                          ? Theme.of(context).textTheme.titleLarge
                          : Theme.of(context).textTheme.headlineSmall)
                      ?.copyWith(color: p.textPrimary),
                ),
              ),
              const Gap(AppSpacing.xs),
              FadeSlideIn(
                delay: const Duration(milliseconds: 120),
                child: Text(
                  message,
                  textAlign: TextAlign.center,
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(color: p.textSecondary, height: 1.55),
                ),
              ),
              if (actionLabel != null && onAction != null) ...<Widget>[
                Gap(compact ? AppSpacing.md : AppSpacing.xl),
                FadeSlideIn(
                  delay: const Duration(milliseconds: 180),
                  child: PrimaryButton(
                    label: actionLabel!,
                    onPressed: onAction,
                    expand: false,
                    size: compact ? ButtonSize.medium : ButtonSize.large,
                    accent: accent,
                  ),
                ),
              ],
              if (secondaryLabel != null && onSecondary != null) ...<Widget>[
                const Gap(AppSpacing.xs),
                FadeSlideIn(
                  delay: const Duration(milliseconds: 220),
                  child: PrimaryButton(
                    label: secondaryLabel!,
                    onPressed: onSecondary,
                    variant: ButtonVariant.ghost,
                    size: ButtonSize.medium,
                    expand: false,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Compact inline error with a retry affordance, used inside cards.
class ErrorNotice extends StatelessWidget {
  const ErrorNotice({
    super.key,
    required this.message,
    this.onRetry,
    this.title = 'Something went wrong',
  });

  final String message;
  final String title;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: p.danger.withOpacity(0.08),
        borderRadius: AppRadius.inner,
        border: Border.all(color: p.danger.withOpacity(0.24)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(Icons.error_outline_rounded, color: p.danger, size: 20),
          const Gap.h(12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: Theme.of(context)
                      .textTheme
                      .titleSmall
                      ?.copyWith(color: p.textPrimary),
                ),
                const Gap(2),
                Text(
                  message,
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: p.textSecondary),
                ),
              ],
            ),
          ),
          if (onRetry != null) ...<Widget>[
            const Gap.h(8),
            PrimaryButton(
              label: 'Retry',
              onPressed: onRetry,
              variant: ButtonVariant.ghost,
              size: ButtonSize.small,
              expand: false,
            ),
          ],
        ],
      ),
    );
  }
}

/// Shown when a feature needs connectivity and there is none.
class OfflineNotice extends StatelessWidget {
  const OfflineNotice({super.key, this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: p.warning.withOpacity(0.10),
        borderRadius: AppRadius.chip,
        border: Border.all(color: p.warning.withOpacity(0.24)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(Icons.cloud_off_rounded, size: 16, color: p.warning),
          const Gap.h(8),
          Flexible(
            child: Text(
              message ?? 'Offline — using your on-device planner',
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: p.warning),
            ),
          ),
        ],
      ),
    );
  }
}
