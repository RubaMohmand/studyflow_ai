import 'package:flutter/material.dart';

import '../core/models/study_task.dart';
import '../core/models/subject.dart';
import '../core/theme/app_palette.dart';
import '../core/theme/app_spacing.dart';
import 'animated_check.dart';
import 'primary_button.dart';
import 'section_header.dart';

/// Timeline row for a single scheduled block.
///
/// Layout: fixed time gutter, a connector rail with a subject-coloured node,
/// then the card. Completing a task desaturates the whole row and strikes the
/// topic through, animated rather than swapped.
class StudyTaskCard extends StatelessWidget {
  const StudyTaskCard({
    super.key,
    required this.task,
    this.onToggle,
    this.onStart,
    this.isFirst = false,
    this.isLast = false,
    this.isNext = false,
    this.showTimeGutter = true,
  });

  final StudyTask task;
  final ValueChanged<bool>? onToggle;
  final VoidCallback? onStart;
  final bool isFirst;
  final bool isLast;

  /// Highlights the block the user should do next.
  final bool isNext;

  final bool showTimeGutter;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Color accent = p.subjectColor(task.accentIndex);
    final bool done = task.completed;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (showTimeGutter) ...<Widget>[
            SizedBox(
              width: 46,
              child: Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: <Widget>[
                    Text(
                      task.startLabel,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            color: done ? p.textTertiary : p.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const Gap(2),
                    Text(
                      task.endLabel,
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: p.textTertiary, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ),
            const Gap.h(10),
            _Rail(
              accent: accent,
              done: done,
              isFirst: isFirst,
              isLast: isLast,
              active: isNext,
            ),
            const Gap.h(12),
          ],
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: AnimatedOpacity(
                duration: AppDuration.medium,
                opacity: done ? 0.55 : 1,
                child: AnimatedContainer(
                  duration: AppDuration.medium,
                  curve: AppCurves.standard,
                  padding: const EdgeInsets.all(AppSpacing.sm + 2),
                  decoration: BoxDecoration(
                    color: done ? p.surfaceAlt : p.surface,
                    borderRadius: AppRadius.inner,
                    border: Border.all(
                      color: isNext && !done
                          ? accent.withOpacity(0.45)
                          : p.border,
                      width: isNext && !done ? 1.4 : 1,
                    ),
                    boxShadow: isNext && !done
                        ? <BoxShadow>[
                            BoxShadow(
                              color: accent.withOpacity(0.16),
                              blurRadius: 22,
                              spreadRadius: -8,
                              offset: const Offset(0, 8),
                            ),
                          ]
                        : null,
                  ),
                  child: Row(
                    children: <Widget>[
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: accent.withOpacity(done ? 0.10 : 0.16),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: Icon(
                          SubjectIcons.forName(task.subjectName),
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
                            Row(
                              children: <Widget>[
                                Flexible(
                                  child: Text(
                                    task.subjectName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(
                                          color: p.textPrimary,
                                          decoration: done
                                              ? TextDecoration.lineThrough
                                              : null,
                                          decorationColor: p.textTertiary,
                                        ),
                                  ),
                                ),
                                if (task.kind != TaskKind.focus) ...<Widget>[
                                  const Gap.h(6),
                                  Pill(
                                    label: task.kind.label,
                                    color: accent,
                                    dense: true,
                                  ),
                                ],
                              ],
                            ),
                            const Gap(3),
                            Text(
                              task.topic,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(color: p.textSecondary),
                            ),
                            const Gap(6),
                            Row(
                              children: <Widget>[
                                Icon(
                                  Icons.schedule_rounded,
                                  size: 12,
                                  color: p.textTertiary,
                                ),
                                const Gap.h(4),
                                Text(
                                  task.durationLabel,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                        color: p.textTertiary,
                                        fontSize: 11.5,
                                      ),
                                ),
                                if (onStart != null && !done) ...<Widget>[
                                  const Spacer(),
                                  PrimaryButton(
                                    label: 'Start',
                                    icon: Icons.play_arrow_rounded,
                                    onPressed: onStart,
                                    size: ButtonSize.small,
                                    expand: false,
                                    variant: isNext
                                        ? ButtonVariant.primary
                                        : ButtonVariant.secondary,
                                    accent: accent,
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                      AnimatedCheck(
                        checked: done,
                        size: 26,
                        color: accent,
                        onChanged: onToggle,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Vertical connector between timeline rows.
///
/// Painted rather than composed from boxes: a Column of Containers cannot
/// stretch a 1.5px line to an unknown height without fighting the constraints,
/// and this also keeps the whole rail to a single layer.
class _Rail extends StatelessWidget {
  const _Rail({
    required this.accent,
    required this.done,
    required this.isFirst,
    required this.isLast,
    required this.active,
  });

  static const double _nodeCenterY = 22;

  final Color accent;
  final bool done;
  final bool isFirst;
  final bool isLast;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;

    return SizedBox(
      width: 12,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(end: active ? 6.0 : 4.5),
        duration: AppDuration.medium,
        curve: AppCurves.emphasized,
        builder: (BuildContext context, double radius, Widget? _) {
          return CustomPaint(
            painter: _RailPainter(
              line: p.isDark
                  ? Colors.white.withOpacity(0.07)
                  : Colors.black.withOpacity(0.07),
              fill: done || active ? accent : p.surfaceHigh,
              ring: done || active ? accent : p.borderStrong,
              glow: active ? accent : null,
              radius: radius,
              centerY: _nodeCenterY,
              drawTop: !isFirst,
              drawBottom: !isLast,
            ),
            child: const SizedBox.expand(),
          );
        },
      ),
    );
  }
}

class _RailPainter extends CustomPainter {
  _RailPainter({
    required this.line,
    required this.fill,
    required this.ring,
    required this.glow,
    required this.radius,
    required this.centerY,
    required this.drawTop,
    required this.drawBottom,
  });

  final Color line;
  final Color fill;
  final Color ring;
  final Color? glow;
  final double radius;
  final double centerY;
  final bool drawTop;
  final bool drawBottom;

  @override
  void paint(Canvas canvas, Size size) {
    final double x = size.width / 2;
    final Paint linePaint = Paint()
      ..color = line
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;

    if (drawTop) {
      canvas.drawLine(Offset(x, 0), Offset(x, centerY - radius - 3), linePaint);
    }
    if (drawBottom && size.height > centerY + radius + 3) {
      canvas.drawLine(
        Offset(x, centerY + radius + 3),
        Offset(x, size.height),
        linePaint,
      );
    }

    final Offset node = Offset(x, centerY);
    if (glow != null) {
      canvas.drawCircle(
        node,
        radius + 3,
        Paint()
          ..color = glow!.withOpacity(0.45)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
    }
    canvas
      ..drawCircle(node, radius, Paint()..color = fill)
      ..drawCircle(
        node,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = ring,
      );
  }

  @override
  bool shouldRepaint(covariant _RailPainter old) =>
      old.radius != radius ||
      old.fill != fill ||
      old.ring != ring ||
      old.glow != glow ||
      old.drawTop != drawTop ||
      old.drawBottom != drawBottom;
}
