import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/models/study_task.dart';
import '../../core/models/subject.dart';
import '../../core/services/haptics.dart';
import '../../core/state/app_controller.dart';
import '../../core/state/subscription_controller.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/date_x.dart';
import '../../widgets/app_scaffold.dart';
import '../../widgets/confetti_overlay.dart';
import '../../widgets/entrance.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/gradient_background.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/progress_ring.dart';
import '../../widgets/section_header.dart';

enum _Phase { focus, breakTime }

/// Pomodoro focus timer.
///
/// Defaults to 25 min focus / 5 min break. When launched from a planned task
/// it uses that task's duration instead, so "Start" on a 45-minute block runs
/// for 45 minutes and ticks the block off on completion.
class FocusTimerScreen extends StatefulWidget {
  const FocusTimerScreen({super.key, this.task});

  final StudyTask? task;

  @override
  State<FocusTimerScreen> createState() => _FocusTimerScreenState();
}

class _FocusTimerScreenState extends State<FocusTimerScreen>
    with WidgetsBindingObserver {
  static const int _defaultFocusMinutes = 25;
  static const int _breakMinutes = 5;

  Timer? _ticker;
  late int _totalSeconds;
  late int _remaining;
  _Phase _phase = _Phase.focus;

  bool _running = false;
  bool _finished = false;
  int _completedFocusBlocks = 0;
  int _sessionMinutesLogged = 0;
  StudyReward? _reward;

  /// Wall-clock anchor so the timer stays accurate if the OS throttles ticks
  /// while the screen is off or the app is backgrounded.
  DateTime? _endsAt;

  int get _focusMinutes =>
      widget.task?.durationMinutes ?? _defaultFocusMinutes;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _totalSeconds = _focusMinutes * 60;
    _remaining = _totalSeconds;

    // Suppress every ad placement for the lifetime of this screen.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<SubscriptionController>().setFocusMode(true);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _running) {
      _syncFromClock();
    }
  }

  void _syncFromClock() {
    final DateTime? endsAt = _endsAt;
    if (endsAt == null) return;
    final int left = endsAt.difference(DateTime.now()).inSeconds;
    setState(() => _remaining = left < 0 ? 0 : left);
    if (_remaining == 0) _complete();
  }

  void _start() {
    if (_running) return;
    Haptics.light();
    setState(() {
      _running = true;
      _endsAt = DateTime.now().add(Duration(seconds: _remaining));
    });
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final DateTime? endsAt = _endsAt;
      final int left = endsAt == null
          ? _remaining - 1
          : endsAt.difference(DateTime.now()).inSeconds;

      setState(() => _remaining = left < 0 ? 0 : left);

      // Gentle countdown cue in the last three seconds.
      if (_remaining > 0 && _remaining <= 3) Haptics.selection();
      if (_remaining <= 0) _complete();
    });
  }

  void _pause() {
    if (!_running) return;
    Haptics.light();
    _ticker?.cancel();
    setState(() {
      _running = false;
      _endsAt = null;
    });
  }

  void _reset() {
    Haptics.medium();
    _ticker?.cancel();
    setState(() {
      _running = false;
      _endsAt = null;
      _remaining = _totalSeconds;
    });
  }

  Future<void> _complete() async {
    _ticker?.cancel();
    if (!mounted) return;

    if (_phase == _Phase.breakTime) {
      // Break over — roll straight back into a focus block.
      Haptics.medium();
      setState(() {
        _phase = _Phase.focus;
        _totalSeconds = _focusMinutes * 60;
        _remaining = _totalSeconds;
        _running = false;
        _endsAt = null;
      });
      return;
    }

    Haptics.success();

    final AppController app = context.read<AppController>();
    final int minutes = _totalSeconds ~/ 60;

    final StudyReward reward = await app.recordFocusSession(
      minutes: minutes,
      subjectName: widget.task?.subjectName ?? 'Focus session',
      subjectId: widget.task?.subjectId,
      taskId: widget.task?.id,
      topic: widget.task?.topic ?? '',
    );

    if (!mounted) return;
    setState(() {
      _running = false;
      _endsAt = null;
      _finished = true;
      _completedFocusBlocks++;
      _sessionMinutesLogged += minutes;
      _reward = reward;
    });
  }

  void _startBreak() {
    Haptics.light();
    setState(() {
      _finished = false;
      _phase = _Phase.breakTime;
      _totalSeconds = _breakMinutes * 60;
      _remaining = _totalSeconds;
    });
    _start();
  }

  void _anotherRound() {
    setState(() {
      _finished = false;
      _phase = _Phase.focus;
      _totalSeconds = _focusMinutes * 60;
      _remaining = _totalSeconds;
    });
    _start();
  }

  /// Leaving early still banks the time actually studied — losing 20 minutes
  /// of real work because the user tapped back is unacceptable.
  Future<void> _exit() async {
    _ticker?.cancel();
    final int elapsed = (_totalSeconds - _remaining) ~/ 60;

    if (_phase == _Phase.focus && elapsed >= 1 && !_finished) {
      await context.read<AppController>().recordFocusSession(
            minutes: elapsed,
            subjectName: widget.task?.subjectName ?? 'Focus session',
            subjectId: widget.task?.subjectId,
            taskId: widget.task?.id,
            topic: widget.task?.topic ?? '',
            completedFully: false,
          );
    }
    if (mounted) Navigator.of(context).pop();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    // Cannot use context here — the controller reference is grabbed eagerly.
    _subscriptionController?.setFocusMode(false);
    super.dispose();
  }

  SubscriptionController? _subscriptionController;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _subscriptionController = context.read<SubscriptionController>();
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final bool isBreak = _phase == _Phase.breakTime;

    final Color accent = isBreak
        ? p.success
        : (widget.task != null
            ? p.subjectColor(widget.task!.accentIndex)
            : p.accent);

    final double progress =
        _totalSeconds == 0 ? 0 : 1 - (_remaining / _totalSeconds);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, Object? _) {
        if (!didPop) _exit();
      },
      child: Scaffold(
        backgroundColor: p.background,
        body: Stack(
          children: <Widget>[
            GradientBackground(
              showParticles: _running,
              intensity: _running ? 1.5 : 1.0,
              particleCount: 18,
              child: SafeArea(
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: AppSpacing.gutter(context),
                  ),
                  child: Column(
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          CircleIconButton(
                            icon: Icons.close_rounded,
                            tooltip: 'End session',
                            onTap: _exit,
                          ),
                          const Spacer(),
                          if (_completedFocusBlocks > 0)
                            Pill(
                              label:
                                  '$_completedFocusBlocks done · ${DateX.duration(_sessionMinutesLogged)}',
                              color: p.success,
                              icon: Icons.check_rounded,
                            ),
                        ],
                      ),
                      Expanded(
                        child: Center(
                          child: SingleChildScrollView(
                            child: _finished
                                ? _CompletionCard(
                                    reward: _reward,
                                    minutes: _totalSeconds ~/ 60,
                                    subjectName:
                                        widget.task?.subjectName ?? 'Focus',
                                    onBreak: _startBreak,
                                    onAgain: _anotherRound,
                                    onDone: () => Navigator.of(context).pop(),
                                  )
                                : _TimerBody(
                                    accent: accent,
                                    isBreak: isBreak,
                                    progress: progress,
                                    remaining: _remaining,
                                    running: _running,
                                    task: widget.task,
                                  ),
                          ),
                        ),
                      ),
                      if (!_finished) ...<Widget>[
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: PrimaryButton(
                                label: _running ? 'Pause' : 'Start',
                                icon: _running
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                                accent: accent,
                                onPressed: _running ? _pause : _start,
                              ),
                            ),
                            const Gap.h(AppSpacing.sm),
                            SizedBox(
                              width: 110,
                              child: PrimaryButton(
                                label: 'Reset',
                                variant: ButtonVariant.secondary,
                                onPressed:
                                    _remaining == _totalSeconds ? null : _reset,
                              ),
                            ),
                          ],
                        ),
                        const Gap(AppSpacing.md),
                        Text(
                          isBreak
                              ? 'Step away from the screen. Stretch.'
                              : 'Phone face down. One topic. No tabs.',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: p.textTertiary),
                        ),
                        const Gap(AppSpacing.lg),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            if (_finished)
              const Positioned.fill(
                child: ConfettiOverlay(play: true, pieces: 64),
              ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------

class _TimerBody extends StatelessWidget {
  const _TimerBody({
    required this.accent,
    required this.isBreak,
    required this.progress,
    required this.remaining,
    required this.running,
    required this.task,
  });

  final Color accent;
  final bool isBreak;
  final double progress;
  final int remaining;
  final bool running;
  final StudyTask? task;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final double ringSize =
        (MediaQuery.of(context).size.width - 88).clamp(200.0, 320.0);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          isBreak ? 'BREAK' : 'FOCUS MODE',
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: accent,
                letterSpacing: 2,
              ),
        ),
        const Gap(AppSpacing.xl),
        // A subtle breathing scale while running makes the ring feel alive
        // without animating anything distracting.
        TweenAnimationBuilder<double>(
          tween: Tween<double>(end: running ? 1.0 : 0.97),
          duration: const Duration(milliseconds: 600),
          curve: AppCurves.emphasized,
          builder: (BuildContext context, double scale, Widget? child) =>
              Transform.scale(scale: scale, child: child),
          child: ProgressRing(
            value: progress,
            size: ringSize,
            strokeWidth: 14,
            duration: const Duration(milliseconds: 900),
            gradientColors: <Color>[
              accent,
              Color.lerp(accent, p.accentAlt, 0.55)!,
              accent,
            ],
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Text(
                  DateX.timer(remaining),
                  style: Theme.of(context).textTheme.displayLarge?.copyWith(
                        fontSize: ringSize * 0.24,
                        color: p.textPrimary,
                        fontFeatures: AppTypography.tabular,
                      ),
                ),
                const Gap(2),
                Text(
                  running ? 'in progress' : 'paused',
                  style: Theme.of(context)
                      .textTheme
                      .labelSmall
                      ?.copyWith(color: p.textTertiary),
                ),
              ],
            ),
          ),
        ),
        const Gap(AppSpacing.xxl),
        if (task != null) ...<Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Icon(
                SubjectIcons.forName(task!.subjectName),
                size: 18,
                color: accent,
              ),
              const Gap.h(8),
              Flexible(
                child: Text(
                  task!.subjectName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context)
                      .textTheme
                      .headlineSmall
                      ?.copyWith(color: p.textPrimary),
                ),
              ),
            ],
          ),
          const Gap(4),
          Text(
            task!.topic,
            textAlign: TextAlign.center,
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(color: p.textSecondary),
          ),
        ] else
          Text(
            isBreak ? 'Break time' : 'Free focus session',
            style: Theme.of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(color: p.textPrimary),
          ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------

class _CompletionCard extends StatelessWidget {
  const _CompletionCard({
    required this.reward,
    required this.minutes,
    required this.subjectName,
    required this.onBreak,
    required this.onAgain,
    required this.onDone,
  });

  final StudyReward? reward;
  final int minutes;
  final String subjectName;
  final VoidCallback onBreak;
  final VoidCallback onAgain;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        FadeSlideIn(
          scaleFrom: 0.8,
          child: Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: <Color>[p.success, p.success.withOpacity(0.6)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              shape: BoxShape.circle,
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: p.success.withOpacity(0.45),
                  blurRadius: 34,
                  spreadRadius: -6,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: const Icon(Icons.check_rounded, color: Colors.white, size: 42),
          ),
        ),
        const Gap(AppSpacing.xl),
        FadeSlideIn(
          delay: const Duration(milliseconds: 100),
          child: Text(
            'Session complete',
            style: Theme.of(context).textTheme.displaySmall,
          ),
        ),
        const Gap(AppSpacing.xs),
        FadeSlideIn(
          delay: const Duration(milliseconds: 160),
          child: Text(
            '${DateX.duration(minutes)} on $subjectName',
            style: Theme.of(context)
                .textTheme
                .bodyLarge
                ?.copyWith(color: p.textSecondary),
          ),
        ),
        const Gap(AppSpacing.xl),
        FadeSlideIn(
          delay: const Duration(milliseconds: 220),
          child: GlassCard(
            glass: true,
            child: Row(
              children: <Widget>[
                Expanded(
                  child: _RewardStat(
                    icon: Icons.bolt_rounded,
                    value: '+${reward?.xp ?? 0}',
                    label: 'XP earned',
                    color: p.warning,
                  ),
                ),
                Container(width: 1, height: 40, color: p.border),
                Expanded(
                  child: _RewardStat(
                    icon: Icons.local_fire_department_rounded,
                    value: '${reward?.streak ?? 0}',
                    label: reward?.streakExtended == true
                        ? 'day streak!'
                        : 'day streak',
                    color: const Color(0xFFFB923C),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (reward?.leveledUp == true) ...<Widget>[
          const Gap(AppSpacing.sm),
          FadeSlideIn(
            delay: const Duration(milliseconds: 300),
            child: Pill(
              label: 'Level ${reward!.newLevel} unlocked',
              icon: Icons.military_tech_rounded,
              color: p.accentSoft,
            ),
          ),
        ],
        const Gap(AppSpacing.xl),
        FadeSlideIn(
          delay: const Duration(milliseconds: 340),
          child: PrimaryButton(
            label: 'Take a 5 min break',
            icon: Icons.coffee_rounded,
            onPressed: onBreak,
          ),
        ),
        const Gap(AppSpacing.xs),
        FadeSlideIn(
          delay: const Duration(milliseconds: 380),
          child: Row(
            children: <Widget>[
              Expanded(
                child: PrimaryButton(
                  label: 'Another round',
                  variant: ButtonVariant.secondary,
                  size: ButtonSize.medium,
                  onPressed: onAgain,
                ),
              ),
              const Gap.h(AppSpacing.xs),
              Expanded(
                child: PrimaryButton(
                  label: 'Done',
                  variant: ButtonVariant.ghost,
                  size: ButtonSize.medium,
                  onPressed: onDone,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RewardStat extends StatelessWidget {
  const _RewardStat({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Column(
      children: <Widget>[
        Icon(icon, color: color, size: 20),
        const Gap(6),
        Text(
          value,
          style: Theme.of(context)
              .textTheme
              .headlineSmall
              ?.copyWith(color: p.textPrimary),
        ),
        const Gap(1),
        Text(
          label,
          style: Theme.of(context)
              .textTheme
              .labelSmall
              ?.copyWith(color: p.textTertiary),
        ),
      ],
    );
  }
}
