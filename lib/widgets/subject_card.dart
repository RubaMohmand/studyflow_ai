import 'package:flutter/material.dart';

import '../core/models/subject.dart';
import '../core/services/haptics.dart';
import '../core/theme/app_palette.dart';
import '../core/theme/app_spacing.dart';
import 'section_header.dart';

/// Subject chip used in exam setup and the AI hub.
///
/// Carries its own accent colour, an icon derived from the subject name, a
/// difficulty control and an optional remove affordance.
class SubjectCard extends StatelessWidget {
  const SubjectCard({
    super.key,
    required this.subject,
    this.onRemove,
    this.onDifficultyChanged,
    this.onTap,
    this.selected = false,
    this.showDifficulty = true,
    this.trailing,
  });

  final Subject subject;
  final VoidCallback? onRemove;
  final ValueChanged<SubjectDifficulty>? onDifficultyChanged;
  final VoidCallback? onTap;
  final bool selected;
  final bool showDifficulty;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Color accent = p.subjectColor(subject.accentIndex);

    return GestureDetector(
      onTap: onTap == null
          ? null
          : () {
              Haptics.selection();
              onTap!();
            },
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: AppDuration.medium,
        curve: AppCurves.standard,
        padding: const EdgeInsets.all(AppSpacing.sm + 2),
        decoration: BoxDecoration(
          color: selected ? accent.withOpacity(0.12) : p.surface,
          borderRadius: AppRadius.inner,
          border: Border.all(
            color: selected ? accent.withOpacity(0.5) : p.border,
            width: selected ? 1.4 : 1,
          ),
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: <Color>[
                    accent.withOpacity(0.28),
                    accent.withOpacity(0.10),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: accent.withOpacity(0.24)),
              ),
              child: Icon(
                SubjectIcons.forName(subject.name),
                size: 19,
                color: accent,
              ),
            ),
            const Gap.h(12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    subject.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(color: p.textPrimary),
                  ),
                  if (showDifficulty) ...<Widget>[
                    const Gap(5),
                    _DifficultySelector(
                      value: subject.difficulty,
                      accent: accent,
                      onChanged: onDifficultyChanged,
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) trailing!,
            if (onRemove != null)
              IconButton(
                onPressed: () {
                  Haptics.light();
                  onRemove!();
                },
                icon: const Icon(Icons.close_rounded, size: 18),
                color: p.textTertiary,
                splashRadius: 20,
                tooltip: 'Remove ${subject.name}',
                constraints: const BoxConstraints.tightFor(
                  width: 44,
                  height: 44,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _DifficultySelector extends StatelessWidget {
  const _DifficultySelector({
    required this.value,
    required this.accent,
    this.onChanged,
  });

  final SubjectDifficulty value;
  final Color accent;
  final ValueChanged<SubjectDifficulty>? onChanged;

  @override
  Widget build(BuildContext context) {
    if (onChanged == null) {
      return Pill(label: value.label, color: accent, dense: true);
    }

    return Row(
      children: SubjectDifficulty.values.map((SubjectDifficulty d) {
        final bool active = d == value;
        return Padding(
          padding: const EdgeInsets.only(right: 6),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              Haptics.selection();
              onChanged!(d);
            },
            child: AnimatedContainer(
              duration: AppDuration.fast,
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                color: active
                    ? accent.withOpacity(0.20)
                    : Colors.transparent,
                borderRadius: AppRadius.chip,
                border: Border.all(
                  color: active
                      ? accent.withOpacity(0.45)
                      : context.palette.border,
                ),
              ),
              child: Text(
                d.label,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: active ? accent : context.palette.textTertiary,
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

/// Selectable chip used for exam types in onboarding and for subject pickers.
class ChoiceChipTile extends StatelessWidget {
  const ChoiceChipTile({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.accentIndex = 0,
    this.subtitle,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final int accentIndex;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Color accent = p.subjectColor(accentIndex);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        Haptics.selection();
        onTap();
      },
      child: AnimatedContainer(
        duration: AppDuration.medium,
        curve: AppCurves.emphasized,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        decoration: BoxDecoration(
          gradient: selected
              ? LinearGradient(
                  colors: <Color>[
                    accent.withOpacity(0.22),
                    accent.withOpacity(0.08),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : null,
          color: selected ? null : p.surface,
          borderRadius: AppRadius.inner,
          border: Border.all(
            color: selected ? accent.withOpacity(0.55) : p.border,
            width: selected ? 1.5 : 1,
          ),
          boxShadow: selected
              ? <BoxShadow>[
                  BoxShadow(
                    color: accent.withOpacity(0.20),
                    blurRadius: 20,
                    spreadRadius: -6,
                    offset: const Offset(0, 8),
                  ),
                ]
              : null,
        ),
        child: Row(
          children: <Widget>[
            if (icon != null) ...<Widget>[
              Icon(
                icon,
                size: 18,
                color: selected ? accent : p.textTertiary,
              ),
              const Gap.h(10),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: selected ? p.textPrimary : p.textSecondary,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w600,
                        ),
                  ),
                  if (subtitle != null) ...<Widget>[
                    const Gap(2),
                    Text(
                      subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: p.textTertiary),
                    ),
                  ],
                ],
              ),
            ),
            AnimatedScale(
              scale: selected ? 1 : 0,
              duration: AppDuration.medium,
              curve: AppCurves.emphasized,
              child: Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: accent,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_rounded,
                  size: 13,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
