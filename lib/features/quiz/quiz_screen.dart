import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/models/quiz.dart';
import '../../core/models/subject.dart';
import '../../core/services/ai/ai_service.dart';
import '../../core/services/haptics.dart';
import '../../core/state/app_controller.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_spacing.dart';
import '../../widgets/app_scaffold.dart';
import '../../widgets/confetti_overlay.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/entrance.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/gradient_background.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/progress_ring.dart';
import '../../widgets/section_header.dart';
import '../../widgets/skeleton.dart';

/// AI quiz runner: generate -> answer -> explain -> score.
class QuizScreen extends StatefulWidget {
  const QuizScreen({
    super.key,
    required this.subject,
    this.questionCount = 10,
  });

  final Subject subject;
  final int questionCount;

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  List<QuizQuestion> _questions = <QuizQuestion>[];
  bool _loading = true;
  String? _error;

  int _index = 0;
  int _correctCount = 0;
  int? _selected;
  bool _revealed = false;
  bool _finished = false;
  QuizAttempt? _attempt;

  @override
  void initState() {
    super.initState();
    _generate();
  }

  Future<void> _generate() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final List<QuizQuestion> questions =
          await context.read<AppController>().ai.generateQuiz(
                QuizRequest(
                  subject: widget.subject.name,
                  count: widget.questionCount,
                  difficulty: widget.subject.difficulty,
                ),
              );
      if (!mounted) return;
      setState(() {
        _questions = questions;
        _loading = false;
      });
    } on AiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not generate this quiz. Please try again.';
        _loading = false;
      });
    }
  }

  QuizQuestion get _current => _questions[_index];

  void _select(int option) {
    if (_revealed) return;

    final bool correct = option == _current.correctIndex;
    if (correct) {
      Haptics.success();
    } else {
      Haptics.warning();
    }

    setState(() {
      _selected = option;
      _revealed = true;
      if (correct) _correctCount++;
    });
  }

  Future<void> _next() async {
    if (_index < _questions.length - 1) {
      Haptics.light();
      setState(() {
        _index++;
        _selected = null;
        _revealed = false;
      });
      return;
    }

    // Last question — record the attempt and show the result card.
    final QuizAttempt attempt = QuizAttempt.create(
      subject: widget.subject.name,
      total: _questions.length,
      correct: _correctCount,
    );
    await context.read<AppController>().recordQuizAttempt(attempt);

    if (!mounted) return;
    Haptics.success();
    setState(() {
      _attempt = attempt;
      _finished = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Color accent = p.subjectColor(widget.subject.accentIndex);

    if (_loading) {
      return AppScaffold(
        title: 'Building your quiz',
        subtitle: '${widget.subject.name} · ${widget.questionCount} questions',
        leading: const BackCircleButton(icon: Icons.close_rounded),
        child: ListView(
          padding: const EdgeInsets.only(top: AppSpacing.lg),
          children: const <Widget>[
            Skeleton(height: 20, borderRadius: 6),
            Gap(AppSpacing.sm),
            Skeleton(width: 220, height: 20, borderRadius: 6),
            Gap(AppSpacing.xl),
            ListSkeleton(count: 4, itemHeight: 62),
          ],
        ),
      );
    }

    if (_error != null || _questions.isEmpty) {
      return AppScaffold(
        title: 'Quiz',
        leading: const BackCircleButton(icon: Icons.close_rounded),
        child: EmptyState(
          icon: Icons.cloud_off_rounded,
          title: "Couldn't build the quiz",
          message: _error ?? 'No questions came back for this subject.',
          actionLabel: 'Try again',
          onAction: _generate,
          secondaryLabel: 'Go back',
          onSecondary: () => Navigator.of(context).pop(),
          accent: accent,
        ),
      );
    }

    if (_finished) {
      return _ResultScreen(
        attempt: _attempt!,
        subject: widget.subject,
        onRetry: () {
          setState(() {
            _index = 0;
            _correctCount = 0;
            _selected = null;
            _revealed = false;
            _finished = false;
          });
          _generate();
        },
      );
    }

    return Scaffold(
      backgroundColor: p.background,
      body: GradientBackground(
        child: SafeArea(
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: AppSpacing.gutter(context),
            ),
            child: Column(
              children: <Widget>[
                // --- Header: progress ---------------------------------
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                  child: Row(
                    children: <Widget>[
                      CircleIconButton(
                        icon: Icons.close_rounded,
                        tooltip: 'Leave quiz',
                        onTap: () => Navigator.of(context).pop(),
                      ),
                      const Gap.h(AppSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Row(
                              children: <Widget>[
                                Text(
                                  'Question ${_index + 1} / ${_questions.length}',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(color: p.textPrimary),
                                ),
                                const Spacer(),
                                Pill(
                                  label: '$_correctCount correct',
                                  color: p.success,
                                  dense: true,
                                ),
                              ],
                            ),
                            const Gap(AppSpacing.xs),
                            ProgressBarLine(
                              value: (_index + (_revealed ? 1 : 0)) /
                                  _questions.length,
                              height: 6,
                              colors: <Color>[accent, p.accentAlt],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // --- Question + options -------------------------------
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.only(top: AppSpacing.lg),
                    children: <Widget>[
                      Text(
                        _current.prompt,
                        key: ValueKey<String>('prompt_${_current.id}'),
                        style: Theme.of(context)
                            .textTheme
                            .headlineSmall
                            ?.copyWith(color: p.textPrimary, height: 1.35),
                      ),
                      if (_current.topic.isNotEmpty) ...<Widget>[
                        const Gap(AppSpacing.sm),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Pill(
                            label: _current.topic,
                            color: accent,
                            dense: true,
                          ),
                        ),
                      ],
                      const Gap(AppSpacing.xl),
                      ...List<Widget>.generate(_current.options.length, (int i) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                          child: _OptionTile(
                            // Keyed per question so the entry animation replays
                            // instead of the old tile morphing into the new one.
                            key: ValueKey<String>('${_current.id}_$i'),
                            index: i,
                            label: _current.options[i],
                            selected: _selected == i,
                            revealed: _revealed,
                            isCorrect: i == _current.correctIndex,
                            accent: accent,
                            onTap: () => _select(i),
                          ),
                        );
                      }),
                      if (_revealed) ...<Widget>[
                        const Gap(AppSpacing.md),
                        FadeSlideIn(
                          offset: 14,
                          child: _ExplanationCard(
                            correct: _selected == _current.correctIndex,
                            explanation: _current.explanation,
                          ),
                        ),
                      ],
                      const Gap(AppSpacing.xxl),
                    ],
                  ),
                ),

                // --- Footer -------------------------------------------
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                  child: PrimaryButton(
                    label: _revealed
                        ? (_index == _questions.length - 1
                            ? 'See results'
                            : 'Next question')
                        : 'Pick an answer',
                    trailingIcon:
                        _revealed ? Icons.arrow_forward_rounded : null,
                    accent: accent,
                    onPressed: _revealed ? _next : null,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    super.key,
    required this.index,
    required this.label,
    required this.selected,
    required this.revealed,
    required this.isCorrect,
    required this.accent,
    required this.onTap,
  });

  final int index;
  final String label;
  final bool selected;
  final bool revealed;
  final bool isCorrect;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;

    // Colour logic: after reveal the correct answer always turns green, and a
    // wrong pick turns red. Untouched options stay neutral and fade back.
    final Color border;
    final Color fill;
    double opacity = 1;

    if (!revealed) {
      border = selected ? accent.withOpacity(0.5) : p.border;
      fill = selected ? accent.withOpacity(0.10) : p.surface;
    } else if (isCorrect) {
      border = p.success.withOpacity(0.55);
      fill = p.success.withOpacity(0.12);
    } else if (selected) {
      border = p.danger.withOpacity(0.55);
      fill = p.danger.withOpacity(0.12);
    } else {
      border = p.border;
      fill = p.surface;
      opacity = 0.5;
    }

    return AnimatedOpacity(
      duration: AppDuration.medium,
      opacity: opacity,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: revealed ? null : onTap,
        child: AnimatedContainer(
          duration: AppDuration.medium,
          curve: AppCurves.emphasized,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.md,
          ),
          decoration: BoxDecoration(
            color: fill,
            borderRadius: AppRadius.inner,
            border: Border.all(color: border, width: revealed ? 1.4 : 1),
          ),
          child: Row(
            children: <Widget>[
              AnimatedContainer(
                duration: AppDuration.medium,
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: revealed && isCorrect
                      ? p.success
                      : (revealed && selected
                          ? p.danger
                          : (selected
                              ? accent
                              : (p.isDark
                                  ? Colors.white.withOpacity(0.07)
                                  : Colors.black.withOpacity(0.05)))),
                  shape: BoxShape.circle,
                ),
                child: revealed && (isCorrect || selected)
                    ? Icon(
                        isCorrect ? Icons.check_rounded : Icons.close_rounded,
                        size: 16,
                        color: Colors.white,
                      )
                    : Text(
                        String.fromCharCode(65 + index),
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: selected ? Colors.white : p.textSecondary,
                        ),
                      ),
              ),
              const Gap.h(12),
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: p.textPrimary,
                        fontWeight:
                            revealed && isCorrect ? FontWeight.w600 : null,
                      ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------

class _ExplanationCard extends StatelessWidget {
  const _ExplanationCard({required this.correct, required this.explanation});

  final bool correct;
  final String explanation;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Color color = correct ? p.success : p.warning;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: AppRadius.inner,
        border: Border.all(color: color.withOpacity(0.24)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                correct
                    ? Icons.check_circle_rounded
                    : Icons.lightbulb_outline_rounded,
                size: 17,
                color: color,
              ),
              const Gap.h(8),
              Text(
                correct ? 'Correct' : 'Not quite',
                style: Theme.of(context)
                    .textTheme
                    .titleSmall
                    ?.copyWith(color: color),
              ),
              const Spacer(),
              if (correct)
                Pill(label: '+20 XP', color: p.warning, dense: true),
            ],
          ),
          const Gap(AppSpacing.xs),
          Text(
            explanation,
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(color: p.textSecondary, height: 1.6),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------

class _ResultScreen extends StatelessWidget {
  const _ResultScreen({
    required this.attempt,
    required this.subject,
    required this.onRetry,
  });

  final QuizAttempt attempt;
  final Subject subject;
  final VoidCallback onRetry;

  String get _headline {
    final double a = attempt.accuracy;
    if (a == 1) return 'Perfect score';
    if (a >= 0.8) return 'Strong work';
    if (a >= 0.6) return 'Getting there';
    if (a >= 0.4) return 'Worth another pass';
    return 'This one needs revision';
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Color accent = p.subjectColor(subject.accentIndex);
    final bool perfect = attempt.accuracy == 1;

    return Scaffold(
      backgroundColor: p.background,
      body: Stack(
        children: <Widget>[
          GradientBackground(
            showParticles: true,
            intensity: 1.3,
            child: SafeArea(
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: AppSpacing.gutter(context),
                ),
                child: Column(
                  children: <Widget>[
                    Expanded(
                      child: Center(
                        child: SingleChildScrollView(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              FadeSlideIn(
                                scaleFrom: 0.85,
                                child: ProgressRing(
                                  value: attempt.accuracy,
                                  size: 180,
                                  strokeWidth: 14,
                                  gradientColors: <Color>[
                                    accent,
                                    p.accentAlt,
                                    accent,
                                  ],
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    mainAxisAlignment:
                                        MainAxisAlignment.center,
                                    children: <Widget>[
                                      Text(
                                        '${(attempt.accuracy * 100).round()}%',
                                        style: Theme.of(context)
                                            .textTheme
                                            .displayMedium
                                            ?.copyWith(color: p.textPrimary),
                                      ),
                                      Text(
                                        '${attempt.correct} of ${attempt.total}',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall
                                            ?.copyWith(color: p.textTertiary),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const Gap(AppSpacing.xl),
                              FadeSlideIn(
                                delay: const Duration(milliseconds: 120),
                                child: Text(
                                  _headline,
                                  style: Theme.of(context)
                                      .textTheme
                                      .displaySmall,
                                ),
                              ),
                              const Gap(AppSpacing.xs),
                              FadeSlideIn(
                                delay: const Duration(milliseconds: 180),
                                child: Text(
                                  '${subject.name} · +${attempt.xpEarned} XP',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodyLarge
                                      ?.copyWith(color: p.textSecondary),
                                ),
                              ),
                              const Gap(AppSpacing.xl),
                              FadeSlideIn(
                                delay: const Duration(milliseconds: 240),
                                child: GlassCard(
                                  glass: true,
                                  child: Row(
                                    children: <Widget>[
                                      Expanded(
                                        child: _ResultStat(
                                          value: '${attempt.correct}',
                                          label: 'correct',
                                          color: p.success,
                                        ),
                                      ),
                                      Container(
                                        width: 1,
                                        height: 36,
                                        color: p.border,
                                      ),
                                      Expanded(
                                        child: _ResultStat(
                                          value:
                                              '${attempt.total - attempt.correct}',
                                          label: 'missed',
                                          color: p.danger,
                                        ),
                                      ),
                                      Container(
                                        width: 1,
                                        height: 36,
                                        color: p.border,
                                      ),
                                      Expanded(
                                        child: _ResultStat(
                                          value: '+${attempt.xpEarned}',
                                          label: 'XP',
                                          color: p.warning,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    FadeSlideIn(
                      delay: const Duration(milliseconds: 300),
                      child: PrimaryButton(
                        label: 'Try another quiz',
                        icon: Icons.refresh_rounded,
                        accent: accent,
                        onPressed: onRetry,
                      ),
                    ),
                    const Gap(AppSpacing.xs),
                    PrimaryButton(
                      label: 'Done',
                      variant: ButtonVariant.ghost,
                      size: ButtonSize.medium,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    const Gap(AppSpacing.lg),
                  ],
                ),
              ),
            ),
          ),
          if (perfect)
            const Positioned.fill(
              child: ConfettiOverlay(play: true, pieces: 80),
            ),
        ],
      ),
    );
  }
}

class _ResultStat extends StatelessWidget {
  const _ResultStat({
    required this.value,
    required this.label,
    required this.color,
  });

  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Column(
      children: <Widget>[
        Text(
          value,
          style: Theme.of(context)
              .textTheme
              .headlineMedium
              ?.copyWith(color: color),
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
