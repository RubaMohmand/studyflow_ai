import 'package:flutter/material.dart';

import '../core/services/haptics.dart';
import '../core/theme/app_palette.dart';
import '../core/theme/app_spacing.dart';

/// Small uppercase eyebrow + title, with an optional trailing text action.
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.eyebrow,
    this.actionLabel,
    this.onAction,
    this.padding = const EdgeInsets.only(bottom: AppSpacing.sm),
  });

  final String title;
  final String? eyebrow;
  final String? actionLabel;
  final VoidCallback? onAction;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Padding(
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                if (eyebrow != null) ...<Widget>[
                  Text(
                    eyebrow!.toUpperCase(),
                    style: Theme.of(context)
                        .textTheme
                        .labelSmall
                        ?.copyWith(color: p.textTertiary),
                  ),
                  const Gap(4),
                ],
                Text(
                  title,
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(color: p.textPrimary),
                ),
              ],
            ),
          ),
          if (actionLabel != null && onAction != null)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                Haptics.selection();
                onAction!();
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: 8,
                ),
                child: Row(
                  children: <Widget>[
                    Text(
                      actionLabel!,
                      style: Theme.of(context)
                          .textTheme
                          .labelLarge
                          ?.copyWith(color: p.accentSoft),
                    ),
                    const Gap.h(2),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: p.accentSoft,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Small pill used for statuses, difficulty and badges.
class Pill extends StatelessWidget {
  const Pill({
    super.key,
    required this.label,
    this.color,
    this.icon,
    this.filled = false,
    this.dense = false,
  });

  final String label;
  final Color? color;
  final IconData? icon;
  final bool filled;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Color c = color ?? p.accentSoft;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: dense ? 8 : 10,
        vertical: dense ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: filled ? c : c.withOpacity(0.12),
        borderRadius: AppRadius.chip,
        border: Border.all(
          color: filled ? Colors.transparent : c.withOpacity(0.26),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(
              icon,
              size: dense ? 11 : 13,
              color: filled ? Colors.white : c,
            ),
            const Gap.h(4),
          ],
          Text(
            label,
            style: TextStyle(
              color: filled ? Colors.white : c,
              fontSize: dense ? 10.5 : 11.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}
