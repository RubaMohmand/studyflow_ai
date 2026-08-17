import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/models/exam.dart';
import '../../core/models/progress_stats.dart';
import '../../core/services/ads/ads_service.dart';
import '../../core/state/app_controller.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/date_x.dart';
import '../../widgets/ad_slot.dart';
import '../../widgets/animated_counter.dart';
import '../../widgets/app_scaffold.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/entrance.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/progress_ring.dart';
import '../../widgets/section_header.dart';
import '../../widgets/skeleton.dart';
import '../../widgets/streak_badge.dart';
import '../../widgets/week_chart.dart';
import '../shell/root_shell.dart';

class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppController app = context.watch<AppController>();
    final AppPalette p = context.palette;

    if (app.isLoading) {
      return Scaffold(
        backgroundColor: p.background,
        body: SafeArea(
          child: Padding(
            padding: EdgeInsets.all(AppSpacing.gutter(context)),
            child: const ListSkeleton(count: 4, itemHeight: 110),
          ),
        ),
      );
    }

    final ProgressStats stats = app.stats;
    final Exam? exam = app.activeExam;

    if (stats.isEmpty) {
      return AppScaffold(
        title: 'Progress',
        child: EmptyState(
          icon: Icons.insights_rounded,
          title: 'No data yet',
          message:
              'Finish a study session or a quiz and your streak, weekly hours '
              'and readiness score start building here.',
          actionLabel: 'Go to today',
          onAction: () => ShellScope.maybeOf(context)?.goToTab(0),
        ),
      );
    }

    return AppScaffold(
      padded: false,
      title: 'Progress',
      subtitle: exam == null
          ? null
          : '${exam.name} · ${exam.daysRemaining} days to go',
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.gutter(context),
          AppSpacing.xs,
          AppSpacing.gutter(context),
          shellBottomPadding(context),
        ),
        children: <Widget>[
          FadeSlideIn(child: _ReadinessCard(stats: stats)),
          const Gap(AppSpacing.md),
          FadeSlideIn(
            delay: const Duration(milliseconds: 80),
            child: _StatRow(stats: stats),
          ),
          const Gap(AppSpacing.lg),
          FadeSlideIn(
            delay: const Duration(milliseconds: 150),
            child: _WeekCard(
              stats: stats,
              goalMinutes: app.profile.dailyGoalMinutes,
            ),
          ),
          if (stats.subjects.isNotEmpty) ...<Widget>[
            const Gap(AppSpacing.lg),
            FadeSlideIn(
              delay: const Duration(milliseconds: 220),
              child: _SubjectsCard(stats: stats),
            ),
          ],
          if (stats.quizzesTaken > 0) ...<Widget>[
            const Gap(AppSpacing.lg),
            FadeSlideIn(
              delay: const Duration(milliseconds: 290),
              child: _QuizCard(
                stats: stats,
                bySubject: app.quizAccuracyBySubject,
              ),
            ),
          ],
          const Gap(AppSpacing.lg),
          const AdSlot(placement: AdPlacement.progressFooter),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------

class _ReadinessCard extends StatelessWidget {
  const _ReadinessCard({required this.stats});

  final ProgressStats stats;

  String get _verdict {
    final double r = stats.readiness;
    if (r >= 0.85) return 'You are in strong shape.';
    if (r >= 0.6) return 'Solid progress — keep the streak alive.';
    if (r >= 0.35) return 'Building momentum. Consistency is the lever.';
    return 'Early days. Finish today’s blocks to move this up.';
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;

    return GlassCard(
      glass: true,
      gradient: LinearGradient(
        colors: <Color>[
          p.accent.withOpacity(0.20),
          p.accentAlt.withOpacity(0.08),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      accent: p.accent,
      child: Row(
        children: <Widget>[
          ProgressRing(
            value: stats.readiness,
            size: 112,
            strokeWidth: 11,
            child: FittedBox(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  AnimatedPercent(
                    value: stats.readiness,
                    style: Theme.of(context)
                        .textTheme
                        .displaySmall
                        ?.copyWith(color: p.textPrimary),
                  ),
                ],
              ),
            ),
          ),
          const Gap.h(AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  'EXAM READINESS',
                  style: Theme.of(context)
                      .textTheme
                      .labelSmall
                      ?.copyWith(color: p.textTertiary),
                ),
                const Gap(6),
                Text(
                  _verdict,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: p.textPrimary,
                        height: 1.4,
                      ),
                ),
                const Gap(AppSpacing.xs),
                Text(
                  'Blends schedule adherence, quiz accuracy and hours studied.',
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: p.textTertiary, fontSize: 11.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------

class _StatRow extends StatelessWidget {
  const _StatRow({required this.stats});

  final ProgressStats stats;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: _MiniStat(
            icon: Icons.local_fire_department_rounded,
            color: const Color(0xFFFB923C),
            value: '${stats.streakDays}',
            label: stats.streakDays == 1 ? 'day streak' : 'day streak',
            footnote: 'Best: ${stats.longestStreak}',
          ),
        ),
        const Gap.h(AppSpacing.sm),
        Expanded(
          child: _MiniStat(
            icon: Icons.schedule_rounded,
            color: const Color(0xFF22D3EE),
            value: DateX.duration(stats.totalMinutes),
            label: 'total studied',
            footnote: '${stats.sessionsCount} sessions',
          ),
        ),
        const Gap.h(AppSpacing.sm),
        Expanded(
          child: _MiniStat(
            icon: Icons.calendar_today_rounded,
            color: const Color(0xFF34D399),
            value: DateX.duration(stats.minutesThisWeek),
            label: 'this week',
            footnote: 'Today: ${DateX.duration(stats.minutesToday)}',
          ),
        ),
      ],
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
    required this.footnote,
  });

  final IconData icon;
  final Color color;
  final String value;
  final String label;
  final String footnote;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;

    return GlassCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.md,
      ),
      borderRadius: AppRadius.inner,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 18, color: color),
          const Gap(AppSpacing.xs),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: Theme.of(context)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(color: p.textPrimary),
            ),
          ),
          const Gap(1),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: p.textSecondary, fontSize: 11),
          ),
          const Gap(3),
          Text(
            footnote,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context)
                .textTheme
                .labelSmall
                ?.copyWith(color: p.textTertiary, letterSpacing: 0),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------

class _WeekCard extends StatelessWidget {
  const _WeekCard({required this.stats, required this.goalMinutes});

  final ProgressStats stats;
  final int goalMinutes;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: SectionHeader(
                  eyebrow: 'This week',
                  title: DateX.duration(stats.minutesThisWeek),
                  padding: EdgeInsets.zero,
                ),
              ),
              StreakBadge(days: stats.streakDays, compact: true),
            ],
          ),
          const Gap(AppSpacing.lg),
          WeekChart(days: stats.week, goalMinutes: goalMinutes),
          const Gap(AppSpacing.sm),
          Row(
            children: <Widget>[
              Container(
                width: 14,
                height: 2,
                color: p.textTertiary.withOpacity(0.5),
              ),
              const Gap.h(6),
              Text(
                'Daily goal · ${DateX.duration(goalMinutes)}',
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: p.textTertiary, fontSize: 11),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------

class _SubjectsCard extends StatelessWidget {
  const _SubjectsCard({required this.stats});

  final ProgressStats stats;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const SectionHeader(
            eyebrow: 'Coverage',
            title: 'Subject completion',
            padding: EdgeInsets.only(bottom: AppSpacing.md),
          ),
          SubjectProgressList(items: stats.subjects),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------

class _QuizCard extends StatelessWidget {
  const _QuizCard({required this.stats, required this.bySubject});

  final ProgressStats stats;
  final Map<String, double> bySubject;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;

    // Surface the weakest subject — the single most actionable number here.
    String? weakest;
    double worst = 1.1;
    bySubject.forEach((String subject, double accuracy) {
      if (accuracy < worst) {
        worst = accuracy;
        weakest = subject;
      }
    });

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const SectionHeader(
            eyebrow: 'Recall',
            title: 'Quiz accuracy',
            padding: EdgeInsets.only(bottom: AppSpacing.md),
          ),
          Row(
            children: <Widget>[
              ProgressRing(
                value: stats.quizAccuracy,
                size: 88,
                strokeWidth: 9,
                gradientColors: <Color>[
                  p.success,
                  p.accentAlt,
                  p.success,
                ],
                child: FittedBox(
                  child: AnimatedPercent(
                    value: stats.quizAccuracy,
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall
                        ?.copyWith(color: p.textPrimary),
                  ),
                ),
              ),
              const Gap.h(AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      '${stats.quizzesTaken} ${stats.quizzesTaken == 1 ? 'quiz' : 'quizzes'} taken',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(color: p.textPrimary),
                    ),
                    if (weakest != null) ...<Widget>[
                      const Gap(AppSpacing.xs),
                      Text(
                        'Weakest area: $weakest (${(worst * 100).round()}%)',
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(color: p.textSecondary),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (bySubject.length > 1) ...<Widget>[
            const Gap(AppSpacing.lg),
            ...bySubject.entries.map(
              (MapEntry<String, double> e) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        e.key,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(color: p.textSecondary),
                      ),
                    ),
                    SizedBox(
                      width: 90,
                      child: ProgressBarLine(
                        value: e.value,
                        height: 6,
                        colors: <Color>[
                          e.value >= 0.7 ? p.success : p.warning,
                          e.value >= 0.7
                              ? p.success.withOpacity(0.6)
                              : p.warning.withOpacity(0.6),
                        ],
                      ),
                    ),
                    const Gap.h(10),
                    SizedBox(
                      width: 38,
                      child: Text(
                        '${(e.value * 100).round()}%',
                        textAlign: TextAlign.right,
                        style: Theme.of(context)
                            .textTheme
                            .titleSmall
                            ?.copyWith(color: p.textPrimary),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
