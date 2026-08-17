import 'package:flutter/material.dart';

import '../core/models/progress_stats.dart';
import '../core/theme/app_palette.dart';
import '../core/theme/app_spacing.dart';
import '../core/utils/date_x.dart';

/// Weekly study bar chart.
///
/// Bars grow on first paint with a per-bar stagger. Today is highlighted with
/// the accent gradient; other days use a muted fill so the eye lands on "now".
class WeekChart extends StatelessWidget {
  const WeekChart({
    super.key,
    required this.days,
    this.height = 140,
    this.goalMinutes,
  });

  final List<DayLoad> days;
  final double height;

  /// Draws a dashed reference line at the daily goal.
  final int? goalMinutes;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;

    if (days.isEmpty) {
      return SizedBox(
        height: height,
        child: Center(
          child: Text(
            'No study data yet',
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: p.textTertiary),
          ),
        ),
      );
    }

    final int peak = days.fold<int>(
      goalMinutes ?? 0,
      (int m, DayLoad d) => d.minutes > m ? d.minutes : m,
    );
    // Never divide by zero, and always leave headroom above the tallest bar.
    final double maxValue = (peak == 0 ? 60 : peak * 1.15).toDouble();

    return SizedBox(
      height: height,
      child: Column(
        children: <Widget>[
          Expanded(
            child: Stack(
              children: <Widget>[
                if (goalMinutes != null && goalMinutes! > 0)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: (goalMinutes! / maxValue) *
                        (height - 26).clamp(0, double.infinity),
                    child: _GoalLine(color: p.textTertiary.withOpacity(0.35)),
                  ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: List<Widget>.generate(days.length, (int i) {
                    final DayLoad d = days[i];
                    return Expanded(
                      child: _Bar(
                        load: d,
                        maxValue: maxValue,
                        delay: Duration(milliseconds: 60 * i),
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
          const Gap(8),
          Row(
            children: days
                .map(
                  (DayLoad d) => Expanded(
                    child: Text(
                      DateX.weekdayShort[d.date.weekday - 1].substring(0, 1),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight:
                            d.isToday ? FontWeight.w700 : FontWeight.w500,
                        color: d.isToday ? p.accentSoft : p.textTertiary,
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({
    required this.load,
    required this.maxValue,
    required this.delay,
  });

  final DayLoad load;
  final double maxValue;
  final Duration delay;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final double ratio = (load.minutes / maxValue).clamp(0.0, 1.0);
    final bool empty = load.minutes == 0;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5),
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(end: ratio),
        // The delay is folded into the curve via an Interval so each bar grows
        // slightly after the previous one without needing seven controllers.
        duration: AppDuration.slow + delay,
        curve: Interval(
          (delay.inMilliseconds / (AppDuration.slow.inMilliseconds +
                  delay.inMilliseconds))
              .clamp(0.0, 0.8),
          1.0,
          curve: AppCurves.emphasized,
        ),
        builder: (BuildContext context, double v, Widget? _) {
          return Align(
            alignment: Alignment.bottomCenter,
            child: FractionallySizedBox(
              // FractionallySizedBox fills its box and aligns the child inside
              // it — without this the bars would float in the middle of the
              // chart instead of growing up from the baseline.
              alignment: Alignment.bottomCenter,
              heightFactor: empty ? 0.02 : v.clamp(0.03, 1.0),
              child: Tooltip(
                message:
                    '${DateX.weekdayShort[load.date.weekday - 1]}: ${DateX.duration(load.minutes)}',
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: empty
                        ? null
                        : LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                            colors: load.isToday
                                ? <Color>[p.accent, p.accentAlt]
                                : <Color>[
                                    p.accent.withOpacity(0.42),
                                    p.accent.withOpacity(0.22),
                                  ],
                          ),
                    color: empty
                        ? (p.isDark
                            ? Colors.white.withOpacity(0.07)
                            : Colors.black.withOpacity(0.06))
                        : null,
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: load.isToday && !empty
                        ? <BoxShadow>[
                            BoxShadow(
                              color: p.accent.withOpacity(0.42),
                              blurRadius: 14,
                              spreadRadius: -4,
                              offset: const Offset(0, 4),
                            ),
                          ]
                        : null,
                  ),
                  child: const SizedBox.expand(),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _GoalLine extends StatelessWidget {
  const _GoalLine({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DashedLinePainter(color: color),
      child: const SizedBox(height: 1, width: double.infinity),
    );
  }
}

class _DashedLinePainter extends CustomPainter {
  _DashedLinePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const double dash = 4;
    const double gap = 5;
    final Paint paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    double x = 0;
    while (x < size.width) {
      canvas.drawLine(Offset(x, 0), Offset(x + dash, 0), paint);
      x += dash + gap;
    }
  }

  @override
  bool shouldRepaint(covariant _DashedLinePainter old) => old.color != color;
}

/// Horizontal subject completion rows used on the Progress screen.
class SubjectProgressList extends StatelessWidget {
  const SubjectProgressList({super.key, required this.items});

  final List<SubjectProgress> items;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;

    return Column(
      children: List<Widget>.generate(items.length, (int i) {
        final SubjectProgress sp = items[i];
        final Color accent = p.subjectColor(sp.subject.accentIndex);

        return Padding(
          padding: EdgeInsets.only(
            bottom: i == items.length - 1 ? 0 : AppSpacing.md,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: accent,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const Gap.h(8),
                  Expanded(
                    child: Text(
                      sp.subject.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context)
                          .textTheme
                          .titleSmall
                          ?.copyWith(color: p.textPrimary),
                    ),
                  ),
                  Text(
                    '${(sp.ratio * 100).round()}%',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: p.textSecondary,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ],
              ),
              const Gap(8),
              TweenAnimationBuilder<double>(
                tween: Tween<double>(end: sp.ratio),
                duration: AppDuration.slow,
                curve: AppCurves.emphasized,
                builder: (BuildContext context, double v, Widget? _) =>
                    ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: v,
                    minHeight: 7,
                    backgroundColor: p.isDark
                        ? Colors.white.withOpacity(0.06)
                        : Colors.black.withOpacity(0.05),
                    valueColor: AlwaysStoppedAnimation<Color>(accent),
                  ),
                ),
              ),
            ],
          ),
        );
      }),
    );
  }
}
