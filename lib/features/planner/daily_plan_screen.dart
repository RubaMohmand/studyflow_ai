import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/models/exam.dart';
import '../../core/models/study_plan.dart';
import '../../core/models/study_task.dart';
import '../../core/services/ads/ads_service.dart';
import '../../core/services/haptics.dart';
import '../../core/state/app_controller.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/date_x.dart';
import '../../widgets/ad_slot.dart';
import '../../widgets/app_scaffold.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/entrance.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/page_transitions.dart';
import '../../widgets/progress_ring.dart';
import '../../widgets/skeleton.dart';
import '../../widgets/study_task_card.dart';
import '../exam/exam_setup_screen.dart';
import '../shell/root_shell.dart';
import '../timer/focus_timer_screen.dart';

/// Day-by-day schedule with a horizontal date strip.
class DailyPlanScreen extends StatefulWidget {
  const DailyPlanScreen({super.key});

  @override
  State<DailyPlanScreen> createState() => _DailyPlanScreenState();
}

class _DailyPlanScreenState extends State<DailyPlanScreen> {
  DateTime _selected = DateX.dayStart(DateTime.now());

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
            child: const ListSkeleton(count: 5),
          ),
        ),
      );
    }

    final StudyPlan? plan = app.activePlan;
    final Exam? exam = app.activeExam;

    if (plan == null || exam == null) {
      return AppScaffold(
        title: 'Your plan',
        child: EmptyState(
          icon: Icons.calendar_month_rounded,
          title: exam == null ? 'No exam yet' : 'No plan yet',
          message: exam == null
              ? 'Add your exam date and subjects, and your daily schedule '
                  'appears here.'
              : 'You have an exam set up but no schedule. Generate one and '
                  'every day gets planned for you.',
          actionLabel: exam == null ? 'Set up my exam' : 'Build my plan',
          onAction: () => Navigator.of(context).push(
            AppRoutes.fadeUp<void>(ExamSetupScreen(existing: exam)),
          ),
        ),
      );
    }

    final List<StudyTask> tasks = plan.tasksForDay(DateX.dayKey(_selected));
    final int planned =
        tasks.fold(0, (int s, StudyTask t) => s + t.durationMinutes);
    final int done = tasks
        .where((StudyTask t) => t.completed)
        .fold(0, (int s, StudyTask t) => s + t.durationMinutes);
    final String? nextId = app.nextTask?.id;

    return AppScaffold(
      padded: false,
      title: 'Your plan',
      subtitle: '${exam.name} · ${exam.daysRemaining} days left',
      actions: <Widget>[
        CircleIconButton(
          icon: Icons.refresh_rounded,
          tooltip: 'Regenerate plan',
          onTap: () => Navigator.of(context).push(
            AppRoutes.fadeUp<void>(ExamSetupScreen(existing: exam)),
          ),
        ),
      ],
      child: Column(
        children: <Widget>[
          _DateStrip(
            plan: plan,
            selected: _selected,
            onSelected: (DateTime d) => setState(() => _selected = d),
          ),
          const Gap(AppSpacing.sm),
          Expanded(
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.gutter(context),
                AppSpacing.xs,
                AppSpacing.gutter(context),
                shellBottomPadding(context),
              ),
              children: <Widget>[
                FadeSlideIn(
                  child: _DaySummary(
                    date: _selected,
                    planned: planned,
                    done: done,
                    taskCount: tasks.length,
                  ),
                ),
                const Gap(AppSpacing.md),
                if (tasks.isEmpty)
                  GlassCard(
                    child: EmptyState(
                      compact: true,
                      icon: Icons.self_improvement_rounded,
                      title: 'Rest day',
                      message:
                          'Nothing scheduled for ${DateX.relativeDay(_selected).toLowerCase()}. '
                          'Recovery is part of the plan.',
                      actionLabel: 'Study anyway',
                      onAction: () => Navigator.of(context)
                          .push(AppRoutes.zoom<void>(const FocusTimerScreen())),
                    ),
                  )
                else
                  ...List<Widget>.generate(tasks.length, (int i) {
                    final StudyTask t = tasks[i];
                    return FadeSlideIn.staggered(
                      index: i,
                      offset: 16,
                      child: StudyTaskCard(
                        key: ValueKey<String>(t.id),
                        task: t,
                        isFirst: i == 0,
                        isLast: i == tasks.length - 1,
                        isNext: t.id == nextId,
                        onToggle: (_) => _toggle(context, t),
                        onStart: () => Navigator.of(context).push(
                          AppRoutes.zoom<void>(FocusTimerScreen(task: t)),
                        ),
                      ),
                    );
                  }),
                const Gap(AppSpacing.lg),
                const AdSlot(placement: AdPlacement.planFooter),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _toggle(BuildContext context, StudyTask task) async {
    final AppController app = context.read<AppController>();
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);

    final bool wasCompleted = task.completed;
    await app.toggleTask(task);

    if (!wasCompleted && mounted) {
      Haptics.success();
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              '${task.subjectName} done · +${task.xpValue} XP',
            ),
            duration: const Duration(seconds: 2),
          ),
        );
    }
  }
}

// ---------------------------------------------------------------------------

class _DateStrip extends StatefulWidget {
  const _DateStrip({
    required this.plan,
    required this.selected,
    required this.onSelected,
  });

  final StudyPlan plan;
  final DateTime selected;
  final ValueChanged<DateTime> onSelected;

  @override
  State<_DateStrip> createState() => _DateStripState();
}

class _DateStripState extends State<_DateStrip> {
  final ScrollController _scroll = ScrollController();

  static const double _itemWidth = 60;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _centerSelected());
  }

  void _centerSelected() {
    if (!_scroll.hasClients) return;
    final List<String> keys = widget.plan.dayKeys;
    final int index = keys.indexOf(DateX.dayKey(widget.selected));
    if (index < 0) return;

    final double target = (index * _itemWidth) -
        (MediaQuery.of(context).size.width / 2) +
        (_itemWidth / 2);
    _scroll.animateTo(
      target.clamp(0, _scroll.position.maxScrollExtent),
      duration: AppDuration.slow,
      curve: AppCurves.emphasized,
    );
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final List<String> keys = widget.plan.dayKeys;

    if (keys.isEmpty) return const SizedBox.shrink();

    return SizedBox(
      height: 74,
      child: ListView.builder(
        controller: _scroll,
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(
          horizontal: AppSpacing.gutter(context) - 4,
        ),
        itemCount: keys.length,
        itemBuilder: (BuildContext context, int i) {
          final DateTime date = DateX.parseDayKey(keys[i]);
          final bool selected = DateX.isSameDay(date, widget.selected);
          final bool isToday = DateX.isSameDay(date, DateTime.now());

          final List<StudyTask> dayTasks = widget.plan.tasksForDay(keys[i]);
          final bool allDone = dayTasks.isNotEmpty &&
              dayTasks.every((StudyTask t) => t.completed);

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              Haptics.selection();
              widget.onSelected(date);
            },
            child: AnimatedContainer(
              duration: AppDuration.medium,
              curve: AppCurves.emphasized,
              width: _itemWidth - 8,
              margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
              decoration: BoxDecoration(
                gradient: selected ? p.accentGradient : null,
                color: selected ? null : p.surface,
                borderRadius: AppRadius.inner,
                border: Border.all(
                  color: selected
                      ? Colors.transparent
                      : (isToday ? p.accent.withOpacity(0.4) : p.border),
                ),
                boxShadow: selected
                    ? <BoxShadow>[
                        BoxShadow(
                          color: p.accent.withOpacity(0.38),
                          blurRadius: 18,
                          spreadRadius: -6,
                          offset: const Offset(0, 8),
                        ),
                      ]
                    : null,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Text(
                    DateX.weekdayShort[date.weekday - 1],
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: selected
                          ? Colors.white.withOpacity(0.85)
                          : p.textTertiary,
                    ),
                  ),
                  const Gap(3),
                  Text(
                    '${date.day}',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: selected ? Colors.white : p.textPrimary,
                    ),
                  ),
                  const Gap(4),
                  AnimatedContainer(
                    duration: AppDuration.fast,
                    width: allDone ? 12 : 5,
                    height: 5,
                    decoration: BoxDecoration(
                      color: allDone
                          ? (selected ? Colors.white : p.success)
                          : (dayTasks.isEmpty
                              ? Colors.transparent
                              : (selected
                                  ? Colors.white.withOpacity(0.55)
                                  : p.textTertiary.withOpacity(0.5))),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------

class _DaySummary extends StatelessWidget {
  const _DaySummary({
    required this.date,
    required this.planned,
    required this.done,
    required this.taskCount,
  });

  final DateTime date;
  final int planned;
  final int done;
  final int taskCount;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final double ratio = planned == 0 ? 0 : done / planned;

    return GlassCard(
      child: Row(
        children: <Widget>[
          ProgressRing(
            value: ratio,
            size: 62,
            strokeWidth: 7,
            showLeadingDot: false,
            child: FittedBox(
              child: Text(
                '${(ratio * 100).round()}%',
                style: Theme.of(context)
                    .textTheme
                    .titleSmall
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
                  DateX.relativeDay(date),
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(color: p.textPrimary),
                ),
                const Gap(3),
                Text(
                  taskCount == 0
                      ? 'No sessions scheduled'
                      : '${DateX.duration(done)} of ${DateX.duration(planned)} · '
                          '$taskCount ${taskCount == 1 ? 'session' : 'sessions'}',
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: p.textSecondary),
                ),
                const Gap(AppSpacing.xs),
                ProgressBarLine(value: ratio, height: 6),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
