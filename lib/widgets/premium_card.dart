import 'package:flutter/material.dart';

import '../core/services/haptics.dart';
import '../core/services/subscription/subscription_service.dart';
import '../core/theme/app_palette.dart';
import '../core/theme/app_spacing.dart';
import 'section_header.dart';

/// Selectable pricing card on the paywall.
class PremiumCard extends StatelessWidget {
  const PremiumCard({
    super.key,
    required this.offer,
    required this.selected,
    required this.onTap,
  });

  final PlanOffer offer;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        Haptics.selection();
        onTap();
      },
      child: AnimatedContainer(
        duration: AppDuration.medium,
        curve: AppCurves.emphasized,
        padding: const EdgeInsets.all(AppSpacing.md + 2),
        decoration: BoxDecoration(
          gradient: selected
              ? LinearGradient(
                  colors: <Color>[
                    p.accent.withOpacity(0.20),
                    p.accentAlt.withOpacity(0.08),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : null,
          color: selected ? null : p.surface,
          borderRadius: AppRadius.card,
          border: Border.all(
            color: selected ? p.accent.withOpacity(0.6) : p.border,
            width: selected ? 1.6 : 1,
          ),
          boxShadow: selected
              ? <BoxShadow>[
                  BoxShadow(
                    color: p.accent.withOpacity(0.24),
                    blurRadius: 28,
                    spreadRadius: -8,
                    offset: const Offset(0, 10),
                  ),
                ]
              : null,
        ),
        child: Row(
          children: <Widget>[
            _Radio(selected: selected),
            const Gap.h(14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Text(
                        offer.title,
                        style: Theme.of(context)
                            .textTheme
                            .titleLarge
                            ?.copyWith(color: p.textPrimary),
                      ),
                      if (offer.badge != null) ...<Widget>[
                        const Gap.h(8),
                        Pill(
                          label: offer.badge!,
                          color: p.success,
                          filled: true,
                          dense: true,
                        ),
                      ],
                    ],
                  ),
                  if (offer.subtitle.isNotEmpty) ...<Widget>[
                    const Gap(3),
                    Text(
                      offer.subtitle,
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: p.textTertiary),
                    ),
                  ],
                ],
              ),
            ),
            const Gap.h(8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  offer.price,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        color: selected ? p.textPrimary : p.textSecondary,
                      ),
                ),
                Text(
                  offer.period,
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: p.textTertiary, fontSize: 11),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Radio extends StatelessWidget {
  const _Radio({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return AnimatedContainer(
      duration: AppDuration.fast,
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: selected ? p.accent : Colors.transparent,
        border: Border.all(
          color: selected ? p.accent : p.borderStrong,
          width: 1.6,
        ),
      ),
      child: AnimatedScale(
        scale: selected ? 1 : 0,
        duration: AppDuration.medium,
        curve: AppCurves.emphasized,
        child: const Icon(Icons.check_rounded, size: 14, color: Colors.white),
      ),
    );
  }
}

/// Compact "Upgrade to Pro" banner used on Home, Progress and Profile.
class UpgradePromo extends StatelessWidget {
  const UpgradePromo({
    super.key,
    required this.onTap,
    this.headline = 'Unlock unlimited AI',
    this.subline = 'Unlimited plans, quizzes and explanations — no ads.',
  });

  final VoidCallback onTap;
  final String headline;
  final String subline;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        Haptics.light();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: <Color>[
              p.accent.withOpacity(0.18),
              p.accentAlt.withOpacity(0.10),
            ],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          borderRadius: AppRadius.card,
          border: Border.all(color: p.accent.withOpacity(0.26)),
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                gradient: p.accentGradient,
                borderRadius: BorderRadius.circular(13),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: p.accent.withOpacity(0.42),
                    blurRadius: 16,
                    spreadRadius: -4,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: const Icon(
                Icons.workspace_premium_rounded,
                color: Colors.white,
                size: 21,
              ),
            ),
            const Gap.h(12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    headline,
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(color: p.textPrimary),
                  ),
                  const Gap(2),
                  Text(
                    subline,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: p.textSecondary),
                  ),
                ],
              ),
            ),
            const Gap.h(6),
            Icon(Icons.arrow_forward_rounded, size: 18, color: p.accentSoft),
          ],
        ),
      ),
    );
  }
}

/// Feature row on the paywall — animated check + label.
class FeatureRow extends StatelessWidget {
  const FeatureRow({super.key, required this.label, this.emphasised = false});

  final String label;
  final bool emphasised;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: <Widget>[
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: p.success.withOpacity(0.14),
              shape: BoxShape.circle,
              border: Border.all(color: p.success.withOpacity(0.28)),
            ),
            child: Icon(Icons.check_rounded, size: 13, color: p.success),
          ),
          const Gap.h(12),
          Expanded(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: p.textPrimary,
                    fontWeight:
                        emphasised ? FontWeight.w600 : FontWeight.w400,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
