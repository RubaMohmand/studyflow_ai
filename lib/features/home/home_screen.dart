import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/models/exam.dart';
import '../../core/models/study_task.dart';
import '../../core/models/subject.dart';
import '../../core/services/ads/ads_service.dart';
import '../../core/state/app_controller.dart';
import '../../core/state/subscription_controller.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/date_x.dart';
import '../../widgets/ad_slot.dart';
import '../../widgets/animated_counter.dart';
import '../../widgets/app_scaffold.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/entrance.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/page_transitions.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/progress_ring.dart';
import '../../widgets/section_header.dart';
import '../../widgets/skeleton.dart';
import '../../widgets/streak_badge.dart';
import '../../widgets/study_task_card.dart';
import '../exam/exam_setup_screen.dart';
import '../shell/root_shell.dart';
import '../timer/focus_timer_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppController app = context.watch<AppController>();
    final AppPalette p = context.palette;

    if (app.isLoading) {
      return Scaffold(
        backgroundColor: p.background,
        body: const SafeArea(child: HomeSkeleton()),
      );
    }

    final Exam? exam = app.activeExam;

    return AppScaffold(
      padded: false,
      child: RefreshIndicator(
        onRefresh: () => app.bootstrap(),
        color: p.accent,
        backgroundColor: p.surface,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            AppSpacing.gutter(context),
            AppSpacing.xs,
            AppSpacing.gutter(context),
            shellBottomPadding(context),
          ),
          children: <Widget>[
            const _GreetingRow(),
            const Gap(AppSpacing.lg),
            if (exam == null)
              const _NoExamState()
            else ...<Widget>[
              FadeSlideIn(child: _ExamHeroCard(exam: exam)),
              const Gap(AppSpacing.md),
              const FadeSlideIn(
                delay: Duration(milliseconds: 90),
                child: _TodayGoalCard(),
              ),
              const Gap(AppSpacing.md),
              const FadeSlideIn(
                delay: Duration(milliseconds: 170),
                child: _ContinueStudyingCard(),
              ),
              const Gap(AppSpacing.lg),
              const FadeSlideIn(
                delay: Duration(milliseconds: 240),
                child: _TodayScheduleSection(),
              ),
              const Gap(AppSpacing.lg),
              const FadeSlideIn(
                delay: Duration(milliseconds: 310),
                child: _QuickActions(),
              ),
              const Gap(AppSpacing.lg),
              const FadeSlideIn(
                delay: Duration(milliseconds: 380),
                child: AdSlot(placement: AdPlacement.homeFooter),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------

class _GreetingRow extends StatelessWidget {
  const _GreetingRow();

  @override
  Widget build(BuildContext context) {
    final AppController app = context.watch<AppController>();
    final AppPalette p = context.palette;

    return FadeSlideIn(
      offset: 12,
      child: Row(
        children: <Widget>[
          Container(
            width: 46,
            height: 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: p.accentGradientSoft,
              shape: BoxShape.circle,
              border: Border.all(color: p.accent.withOpacity(0.24)),
            ),
            child: Text(
              app.profile.avatarEmoji,
              style: const TextStyle(fontSize: 20),
            ),
          ),
          const Gap.h(12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  '${DateX.greeting()} 👋',
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(color: p.textSecondary),
                ),
                const Gap(1),
                Text(
                  app.profile.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context)
                      .textTheme
                      .headlineSmall
                      ?.copyWith(color: p.textPrimary),
                ),
              ],
            ),
          ),
          StreakBadge(
            days: app.profile.streakDays,
            onTap: () => ShellScope.maybeOf(context)?.goToTab(3),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------

class _ExamHeroCard extends StatelessWidget {
  const _ExamHeroCard({required this.exam});

  final Exam exam;

  @override
  Widget build(BuildContext context) {
    final AppController app = context.watch<AppController>();
    final AppPalette p = context.palette;
    final int days = exam.daysRemaining;

    return GlassCard(
      glass: true,
      gradient: LinearGradient(
        colors: <Color>[
          p.accent.withOpacity(0.22),
          p.accentAlt.withOpacity(0.10),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      accent: p.accent,
      onTap: () => ShellScope.maybeOf(context)?.goToTab(1),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Flexible(
                      child: Text(
                        exam.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context)
                            .textTheme
                            .headlineMedium
                            ?.copyWith(color: p.textPrimary),
                      ),
                    ),
                    const Gap.h(8),
                    Pill(label: exam.type, color: p.accentSoft, dense: true),
                  ],
                ),
                const Gap(AppSpacing.md),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: <Widget>[
                    AnimatedCounter(
                      value: days,
                      style: Theme.of(context)
                          .textTheme
                          .displayLarge
                          ?.copyWith(color: p.textPrimary),
                    ),
                    const Gap.h(8),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        days == 1 ? 'day left' : 'days remaining',
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(color: p.textSecondary),
                      ),
                    ),
                  ],
                ),
                const Gap(6),
                Text(
                  DateX.mediumDate(exam.date),
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: p.textTertiary),
                ),
              ],
            ),
          ),
          const Gap.h(AppSpacing.sm),
          ProgressRing(
            value: app.preparation,
            size: 92,
            strokeWidth: 9,
            child: FittedBox(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  AnimatedPercent(
                    value: app.preparation,
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall
                        ?.copyWith(color: p.textPrimary),
                  ),
                  Text(
                    'ready',
                    style: Theme.of(context)
                        .textTheme
                        .labelSmall
                        ?.copyWith(color: p.textTertiary),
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

// ---------------------------------------------------------------------------

class _TodayGoalCard extends StatelessWidget {
  const _TodayGoalCard();

  @override
  Widget build(BuildContext context) {
    final AppController app = context.watch<AppController>();
    final AppPalette p = context.palette;

    final int done = app.todayCompletedMinutes;
    final int goal = app.todayGoalMinutes;
    final bool complete = goal > 0 && done >= goal;

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(
                "TODAY'S GOAL",
                style: Theme.of(context)
                    .textTheme
                    .labelSmall
                    ?.copyWith(color: p.textTertiary),
              ),
              const Spacer(),
              if (complete)
                Pill(
                  label: 'Goal reached',
                  color: p.success,
                  icon: Icons.check_rounded,
                  dense: true,
                ),
            ],
          ),
          const Gap(AppSpacing.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: <Widget>[
              AnimatedCounter(
                value: done,
                formatter: (num v) => DateX.duration(v.round()),
                style: Theme.of(context).textTheme.displaySmall?.copyWith(
                      color: complete ? p.success : p.textPrimary,
                    ),
              ),
              const Gap.h(6),
              Text(
                '/ ${DateX.duration(goal)}',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(color: p.textTertiary),
              ),
            ],
          ),
          const Gap(AppSpacing.md),
          ProgressBarLine(
            value: app.todayProgress,
            colors: complete
                ? <Color>[p.success, p.success.withOpacity(0.7)]
                : null,
          ),
          const Gap(AppSpacing.xs + 2),
          Text(
            complete
                ? "You've hit today's target. Anything more is a bonus."
                : '${DateX.duration((goal - done).clamp(0, goal))} left to hit today\'s target',
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: p.textSecondary),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------

class _ContinueStudyingCard extends StatelessWidget {
  const _ContinueStudyingCard();

  @override
  Widget build(BuildContext context) {
    final AppController app = context.watch<AppController>();
    final AppPalette p = context.palette;
    final StudyTask? next = app.nextTask;

    if (next == null) {
      return GlassCard(
        child: Row(
          children: <Widget>[
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: p.success.withOpacity(0.14),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(Icons.done_all_rounded, color: p.success, size: 21),
            ),
            const Gap.h(12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    'All caught up',
                    style: Theme.of(context)
                        .textTheme
                        .titleLarge
                        ?.copyWith(color: p.textPrimary),
                  ),
                  const Gap(2),
                  Text(
                    'Every scheduled block is done. Start a free session?',
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: p.textSecondary),
                  ),
                ],
              ),
            ),
            const Gap.h(8),
            PrimaryButton(
              label: 'Focus',
              icon: Icons.play_arrow_rounded,
              size: ButtonSize.small,
              expand: false,
              onPressed: () => Navigator.of(context).push(
                AppRoutes.zoom<void>(const FocusTimerScreen()),
              ),
            ),
          ],
        ),
      );
    }

    final Color accent = p.subjectColor(next.accentIndex);

    return GlassCard(
      accent: accent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: <Color>[
                      accent.withOpacity(0.30),
                      accent.withOpacity(0.10),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: accent.withOpacity(0.26)),
                ),
                child: Icon(
                  SubjectIcons.forName(next.subjectName),
                  color: accent,
                  size: 22,
                ),
              ),
              const Gap.h(12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      'CONTINUE STUDYING',
                      style: Theme.of(context)
                          .textTheme
                          .labelSmall
                          ?.copyWith(color: p.textTertiary),
                    ),
                    const Gap(4),
                    Text(
                      '${next.subjectName} — ${next.topic}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context)
                          .textTheme
                          .titleLarge
                          ?.copyWith(color: p.textPrimary),
                    ),
                    const Gap(4),
                    Row(
                      children: <Widget>[
                        Icon(
                          Icons.schedule_rounded,
                          size: 12,
                          color: p.textTertiary,
                        ),
                        const Gap.h(4),
                        Text(
                          next.isToday
                              ? '${next.startLabel} · ${next.durationMinutes} min'
                              : '${DateX.relativeDay(next.date)} · ${next.startLabel}',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: p.textTertiary),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Gap(AppSpacing.md),
          PrimaryButton(
            label: 'Quick Start Focus',
            icon: Icons.bolt_rounded,
            accent: accent,
            onPressed: () => Navigator.of(context).push(
              AppRoutes.zoom<void>(FocusTimerScreen(task: next)),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------

class _TodayScheduleSection extends StatelessWidget {
  const _TodayScheduleSection();

  @override
  Widget build(BuildContext context) {
    final AppController app = context.watch<AppController>();
    final AppPalette p = context.palette;
    final List<StudyTask> tasks = app.todayTasks;

    if (tasks.isEmpty) {
      return GlassCard(
        child: EmptyState(
          compact: true,
          icon: Icons.event_available_rounded,
          title: 'Nothing scheduled today',
          message: app.hasPlan
              ? 'Your plan gives you today off. Start a free focus session if '
                  'you want to get ahead.'
              : 'Generate a plan and your daily schedule will appear here.',
          actionLabel: app.hasPlan ? 'Start a session' : 'Build my plan',
          onAction: () {
            if (app.hasPlan) {
              Navigator.of(context)
                  .push(AppRoutes.zoom<void>(const FocusTimerScreen()));
            } else {
              ShellScope.maybeOf(context)?.goToTab(2);
            }
          },
        ),
      );
    }

    final List<StudyTask> preview = tasks.take(3).toList();
    final int remaining = tasks.length - preview.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SectionHeader(
          eyebrow: DateX.shortDate(DateTime.now()),
          title: "Today's schedule",
          actionLabel: 'Full plan',
          onAction: () => ShellScope.maybeOf(context)?.goToTab(1),
        ),
        ...List<Widget>.generate(preview.length, (int i) {
          final StudyTask t = preview[i];
          return StudyTaskCard(
            task: t,
            isFirst: i == 0,
            isLast: i == preview.length - 1 && remaining == 0,
            isNext: t.id == app.nextTask?.id,
            onToggle: (_) => _toggle(context, t),
            onStart: () => Navigator.of(context)
                .push(AppRoutes.zoom<void>(FocusTimerScreen(task: t))),
          );
        }),
        if (remaining > 0)
          Padding(
            padding: const EdgeInsets.only(left: 68, top: 2),
            child: Text(
              '+$remaining more ${remaining == 1 ? 'block' : 'blocks'} today',
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: p.textTertiary),
            ),
          ),
      ],
    );
  }

  Future<void> _toggle(BuildContext context, StudyTask task) async {
    await context.read<AppController>().toggleTask(task);
  }
}

// ---------------------------------------------------------------------------

class _QuickActions extends StatelessWidget {
  const _QuickActions();

  @override
  Widget build(BuildContext context) {
    final bool isPro = context.watch<SubscriptionController>().isPro;

    return Row(
      children: <Widget>[
        Expanded(
          child: _ActionTile(
            icon: Icons.quiz_rounded,
            label: 'AI Quiz',
            sublabel: isPro ? 'Unlimited' : 'Test recall',
            accentIndex: 2,
            onTap: () => ShellScope.maybeOf(context)?.goToTab(2),
          ),
        ),
        const Gap.h(AppSpacing.sm),
        Expanded(
          child: _ActionTile(
            icon: Icons.timer_outlined,
            label: 'Focus',
            sublabel: '25 min',
            accentIndex: 3,
            onTap: () => Navigator.of(context)
                .push(AppRoutes.zoom<void>(const FocusTimerScreen())),
          ),
        ),
        const Gap.h(AppSpacing.sm),
        Expanded(
          child: _ActionTile(
            icon: Icons.tune_rounded,
            label: 'Exam',
            sublabel: 'Edit setup',
            accentIndex: 5,
            onTap: () {
              final Exam? exam = context.read<AppController>().activeExam;
              Navigator.of(context).push(
                AppRoutes.fadeUp<void>(ExamSetupScreen(existing: exam)),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.label,
    required this.sublabel,
    required this.accentIndex,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String sublabel;
  final int accentIndex;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Color accent = p.subjectColor(accentIndex);

    return GlassCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.md,
      ),
      borderRadius: AppRadius.inner,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: accent.withOpacity(0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 18, color: accent),
          ),
          const Gap(AppSpacing.xs),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context)
                .textTheme
                .titleSmall
                ?.copyWith(color: p.textPrimary),
          ),
          const Gap(1),
          Text(
            sublabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: p.textTertiary, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------

class _NoExamState extends StatelessWidget {
  const _NoExamState();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xxl),
      child: EmptyState(
        icon: Icons.rocket_launch_rounded,
        title: 'Tell us your exam date',
        message:
            "Add your exam, subjects and how long you can study each day. "
            "We'll build the schedule.",
        actionLabel: 'Set up my exam',
        onAction: () => Navigator.of(context)
            .push(AppRoutes.fadeUp<void>(const ExamSetupScreen())),
      ),
    );
  }
}
