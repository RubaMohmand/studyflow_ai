import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/models/exam.dart';
import '../../core/models/study_plan.dart';
import '../../core/services/ai/ai_service.dart';
import '../../core/services/haptics.dart';
import '../../core/state/app_controller.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/date_x.dart';
import '../../widgets/confetti_overlay.dart';
import '../../widgets/entrance.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/gradient_background.dart';
import '../../widgets/page_transitions.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/progress_ring.dart';
import '../../widgets/section_header.dart';
import '../shell/root_shell.dart';

/// Full-screen AI generation experience.
///
/// The stage labels come from real [AiProgress] events emitted by whichever
/// provider is active, so the screen reflects actual work rather than a timer.
class PlanGenerationScreen extends StatefulWidget {
  const PlanGenerationScreen({
    super.key,
    required this.exam,
    this.isFirstRun = false,
  });

  final Exam exam;
  final bool isFirstRun;

  @override
  State<PlanGenerationScreen> createState() => _PlanGenerationScreenState();
}

class _PlanGenerationScreenState extends State<PlanGenerationScreen> {
  static const List<String> _stages = <String>[
    'Analyzing your exam…',
    'Analyzing subjects…',
    'Calculating study time…',
    'Creating your schedule…',
  ];

  int _stage = 0;
  double _fraction = 0.05;
  String _message = 'Analyzing your exam…';

  StudyPlan? _plan;
  String? _error;
  bool _celebrate = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _run());
  }

  Future<void> _run() async {
    setState(() {
      _error = null;
      _plan = null;
      _stage = 0;
      _fraction = 0.05;
      _message = _stages.first;
    });

    try {
      final StudyPlan plan =
          await context.read<AppController>().generatePlan(
                widget.exam,
                onProgress: (AiProgress progress) {
                  if (!mounted) return;
                  setState(() {
                    _stage = progress.stage;
                    _fraction = progress.fraction;
                    _message = progress.message;
                  });
                },
              );

      if (!mounted) return;
      Haptics.success();
      setState(() {
        _plan = plan;
        _celebrate = true;
        _fraction = 1;
      });
    } on AiException catch (e) {
      if (!mounted) return;
      Haptics.warning();
      setState(() => _error = e.message);
    } catch (_) {
      if (!mounted) return;
      Haptics.warning();
      setState(() => _error = 'We could not build your plan. Please try again.');
    }
  }

  void _finish() {
    Navigator.of(context).pushAndRemoveUntil(
      AppRoutes.fade(const RootShell()),
      (Route<dynamic> route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;

    return PopScope(
      // Leaving mid-generation would orphan the exam without a plan.
      canPop: _plan != null || _error != null,
      child: Scaffold(
        backgroundColor: p.background,
        body: Stack(
          children: <Widget>[
            GradientBackground(
              showParticles: true,
              intensity: 1.4,
              particleCount: 28,
              child: SafeArea(
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: AppSpacing.gutter(context),
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: AppSpacing.maxContentWidth,
                      ),
                      child: SwapTransition(
                        child: _error != null
                            ? _ErrorView(
                                key: const ValueKey<String>('error'),
                                message: _error!,
                                onRetry: _run,
                                onBack: () => Navigator.of(context).maybePop(),
                              )
                            : _plan != null
                                ? _ReadyView(
                                    key: const ValueKey<String>('ready'),
                                    plan: _plan!,
                                    exam: widget.exam,
                                    onContinue: _finish,
                                  )
                                : _LoadingView(
                                    key: const ValueKey<String>('loading'),
                                    stages: _stages,
                                    stage: _stage,
                                    fraction: _fraction,
                                    message: _message,
                                  ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (_celebrate)
              const Positioned.fill(
                child: ConfettiOverlay(play: true, pieces: 70),
              ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------

class _LoadingView extends StatelessWidget {
  const _LoadingView({
    super.key,
    required this.stages,
    required this.stage,
    required this.fraction,
    required this.message,
  });

  final List<String> stages;
  final int stage;
  final double fraction;
  final String message;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        ProgressRing(
          value: fraction,
          size: 176,
          strokeWidth: 12,
          duration: const Duration(milliseconds: 700),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              TweenAnimationBuilder<double>(
                tween: Tween<double>(end: fraction),
                duration: const Duration(milliseconds: 700),
                curve: AppCurves.emphasized,
                builder: (BuildContext context, double v, Widget? _) => Text(
                  '${(v * 100).round()}%',
                  style: Theme.of(context)
                      .textTheme
                      .displaySmall
                      ?.copyWith(color: p.textPrimary),
                ),
              ),
              Text(
                'building',
                style: Theme.of(context)
                    .textTheme
                    .labelSmall
                    ?.copyWith(color: p.textTertiary),
              ),
            ],
          ),
        ),
        const Gap(AppSpacing.xxl),
        AnimatedSwitcher(
          duration: AppDuration.medium,
          child: Text(
            message,
            key: ValueKey<String>(message),
            textAlign: TextAlign.center,
            style: Theme.of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(color: p.textPrimary),
          ),
        ),
        const Gap(AppSpacing.xl),
        // Checklist of the stages, ticking off as they complete.
        Column(
          children: List<Widget>.generate(stages.length, (int i) {
            final bool done = i < stage;
            final bool active = i == stage;
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: AnimatedOpacity(
                duration: AppDuration.medium,
                opacity: done ? 0.55 : (active ? 1 : 0.3),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    SizedBox(
                      width: 18,
                      height: 18,
                      child: done
                          ? Icon(
                              Icons.check_circle_rounded,
                              size: 16,
                              color: p.success,
                            )
                          : active
                              ? CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor:
                                      AlwaysStoppedAnimation<Color>(p.accent),
                                )
                              : Icon(
                                  Icons.circle_outlined,
                                  size: 14,
                                  color: p.textTertiary,
                                ),
                    ),
                    const Gap.h(10),
                    Text(
                      stages[i],
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: active ? p.textPrimary : p.textSecondary,
                          ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------

class _ReadyView extends StatelessWidget {
  const _ReadyView({
    super.key,
    required this.plan,
    required this.exam,
    required this.onContinue,
  });

  final StudyPlan plan;
  final Exam exam;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final int days = plan.dayKeys.length;

    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          FadeSlideIn(
            scaleFrom: 0.8,
            child: Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                gradient: p.accentGradient,
                shape: BoxShape.circle,
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: p.accent.withOpacity(0.5),
                    blurRadius: 36,
                    spreadRadius: -6,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: const Icon(
                Icons.auto_awesome,
                color: Colors.white,
                size: 36,
              ),
            ),
          ),
          const Gap(AppSpacing.xl),
          FadeSlideIn(
            delay: const Duration(milliseconds: 110),
            child: Text(
              'Your plan is ready',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.displaySmall,
            ),
          ),
          const Gap(AppSpacing.md),
          FadeSlideIn(
            delay: const Duration(milliseconds: 190),
            child: GlassCard(
              glass: true,
              child: Column(
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: _Stat(
                          value: '$days',
                          label: days == 1 ? 'day' : 'days',
                        ),
                      ),
                      _Divider(color: p.border),
                      Expanded(
                        child: _Stat(
                          value: '${plan.tasks.length}',
                          label: 'sessions',
                        ),
                      ),
                      _Divider(color: p.border),
                      Expanded(
                        child: _Stat(
                          value: DateX.duration(plan.dailyGoalMinutes),
                          label: 'per day',
                        ),
                      ),
                    ],
                  ),
                  const Gap(AppSpacing.md),
                  Divider(color: p.border, height: 1),
                  const Gap(AppSpacing.md),
                  Text(
                    plan.strategy,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: p.textSecondary,
                          height: 1.6,
                        ),
                  ),
                  const Gap(AppSpacing.sm),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Pill(
                      label: plan.generatedBy == 'on-device'
                          ? 'Built on device'
                          : 'Built with StudyFlow Cloud',
                      icon: plan.generatedBy == 'on-device'
                          ? Icons.phone_iphone_rounded
                          : Icons.cloud_done_rounded,
                      color: p.textTertiary,
                      dense: true,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Gap(AppSpacing.xl),
          FadeSlideIn(
            delay: const Duration(milliseconds: 280),
            child: PrimaryButton(
              label: 'Start studying',
              icon: Icons.arrow_forward_rounded,
              onPressed: onContinue,
            ),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Column(
      children: <Widget>[
        FittedBox(
          child: Text(
            value,
            style: Theme.of(context)
                .textTheme
                .headlineMedium
                ?.copyWith(color: p.textPrimary),
          ),
        ),
        const Gap(2),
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

class _Divider extends StatelessWidget {
  const _Divider({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) =>
      Container(width: 1, height: 34, color: color);
}

// ---------------------------------------------------------------------------

class _ErrorView extends StatelessWidget {
  const _ErrorView({
    super.key,
    required this.message,
    required this.onRetry,
    required this.onBack,
  });

  final String message;
  final VoidCallback onRetry;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 76,
          height: 76,
          decoration: BoxDecoration(
            color: p.danger.withOpacity(0.12),
            shape: BoxShape.circle,
            border: Border.all(color: p.danger.withOpacity(0.28)),
          ),
          child: Icon(Icons.cloud_off_rounded, color: p.danger, size: 32),
        ),
        const Gap(AppSpacing.lg),
        Text(
          "Couldn't build your plan",
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const Gap(AppSpacing.xs),
        Text(
          message,
          textAlign: TextAlign.center,
          style: Theme.of(context)
              .textTheme
              .bodyMedium
              ?.copyWith(color: p.textSecondary),
        ),
        const Gap(AppSpacing.xl),
        PrimaryButton(
          label: 'Try again',
          icon: Icons.refresh_rounded,
          onPressed: onRetry,
        ),
        const Gap(AppSpacing.xs),
        PrimaryButton(
          label: 'Back to setup',
          variant: ButtonVariant.ghost,
          size: ButtonSize.medium,
          onPressed: onBack,
        ),
      ],
    );
  }
}
