import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/models/exam.dart';
import '../../core/models/subject.dart';
import '../../core/services/ai/ai_service.dart';
import '../../core/services/haptics.dart';
import '../../core/services/usage_tracker.dart';
import '../../core/state/app_controller.dart';
import '../../core/state/subscription_controller.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_spacing.dart';
import '../../widgets/app_scaffold.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/entrance.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/page_transitions.dart';
import '../../widgets/premium_card.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/section_header.dart';
import '../exam/exam_setup_screen.dart';
import '../quiz/quiz_screen.dart';
import '../shell/root_shell.dart';
import '../subscription/premium_screen.dart';

/// The "AI" tab: everything generative in one place, with the free-tier
/// allowance shown up front rather than discovered at the point of failure.
class AiHubScreen extends StatefulWidget {
  const AiHubScreen({super.key});

  @override
  State<AiHubScreen> createState() => _AiHubScreenState();
}

class _AiHubScreenState extends State<AiHubScreen> {
  String? _selectedSubjectId;
  int _questionCount = 10;

  @override
  Widget build(BuildContext context) {
    final AppController app = context.watch<AppController>();
    final SubscriptionController subs = context.watch<SubscriptionController>();
    final AppPalette p = context.palette;
    final Exam? exam = app.activeExam;

    return AppScaffold(
      padded: false,
      title: 'AI Studio',
      subtitle: app.ai.providerLabel,
      actions: <Widget>[
        if (!subs.isPro)
          CircleIconButton(
            icon: Icons.workspace_premium_rounded,
            tooltip: 'Upgrade to Pro',
            color: p.accentSoft,
            onTap: () => PremiumScreen.open(context),
          ),
      ],
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.gutter(context),
          AppSpacing.xs,
          AppSpacing.gutter(context),
          shellBottomPadding(context),
        ),
        children: <Widget>[
          // Both branches of the guard matter: an exam with zero subjects
          // would make the quiz builder's `subjects.first` throw.
          if (exam == null || exam.subjects.isEmpty)
            EmptyState(
              icon: Icons.auto_awesome,
              title: exam == null ? 'Set up an exam first' : 'Add a subject',
              message: exam == null
                  ? 'The AI needs to know what you are preparing for before it '
                      'can plan or quiz you.'
                  : 'Your exam has no subjects yet, so there is nothing to '
                      'plan or quiz on.',
              actionLabel: exam == null ? 'Set up my exam' : 'Add subjects',
              onAction: () => Navigator.of(context).push(
                AppRoutes.fadeUp<void>(ExamSetupScreen(existing: exam)),
              ),
            )
          else ...<Widget>[
            // --- Plan generation -----------------------------------------
            FadeSlideIn(
              child: _AiActionCard(
                icon: Icons.event_note_rounded,
                accentIndex: 0,
                title: 'Rebuild my study plan',
                description:
                    'Regenerate the whole schedule from today to exam day, '
                    'weighted by subject difficulty.',
                allowance: app.usage.allowanceLabel(
                  AiFeature.plan,
                  isPro: subs.isPro,
                ),
                enabled: app.usage.canUse(AiFeature.plan, isPro: subs.isPro),
                actionLabel: 'Rebuild plan',
                onAction: () => Navigator.of(context).push(
                  AppRoutes.fadeUp<void>(ExamSetupScreen(existing: exam)),
                ),
                onLocked: () => PremiumScreen.open(context),
              ),
            ),
            const Gap(AppSpacing.md),

            // --- Quiz -----------------------------------------------------
            FadeSlideIn(
              delay: const Duration(milliseconds: 90),
              child: _QuizBuilder(
                exam: exam,
                selectedSubjectId: _selectedSubjectId,
                questionCount: _questionCount,
                allowance: app.usage.allowanceLabel(
                  AiFeature.quiz,
                  isPro: subs.isPro,
                ),
                canGenerate:
                    app.usage.canUse(AiFeature.quiz, isPro: subs.isPro),
                onSubjectChanged: (String id) =>
                    setState(() => _selectedSubjectId = id),
                onCountChanged: (int c) => setState(() => _questionCount = c),
                onStart: _startQuiz,
                onLocked: () => PremiumScreen.open(context),
              ),
            ),
            const Gap(AppSpacing.md),

            // --- Explanations ---------------------------------------------
            FadeSlideIn(
              delay: const Duration(milliseconds: 170),
              child: _AiActionCard(
                icon: Icons.lightbulb_outline_rounded,
                accentIndex: 4,
                title: 'Explain a concept',
                description:
                    'Stuck on something? Get a short, exam-focused explanation '
                    'for any topic in your subjects.',
                allowance: app.usage.allowanceLabel(
                  AiFeature.explanation,
                  isPro: subs.isPro,
                ),
                enabled: app.usage
                    .canUse(AiFeature.explanation, isPro: subs.isPro),
                actionLabel: 'Ask AI',
                onAction: () => _askExplanation(exam),
                onLocked: () => PremiumScreen.open(context),
              ),
            ),

            if (!subs.isPro) ...<Widget>[
              const Gap(AppSpacing.lg),
              FadeSlideIn(
                delay: const Duration(milliseconds: 250),
                child: UpgradePromo(
                  headline: 'Hitting the daily limit?',
                  subline:
                      'Pro gives you unlimited plans, quizzes and explanations.',
                  onTap: () => PremiumScreen.open(context),
                ),
              ),
            ],

            const Gap(AppSpacing.lg),
            FadeSlideIn(
              delay: const Duration(milliseconds: 310),
              child: _ProviderNote(providerLabel: app.ai.providerLabel),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _startQuiz() async {
    final AppController app = context.read<AppController>();
    final Exam? exam = app.activeExam;
    if (exam == null || exam.subjects.isEmpty) return;

    final Subject subject = exam.subjects.firstWhere(
      (Subject s) => s.id == _selectedSubjectId,
      orElse: () => exam.subjects.first,
    );

    Haptics.light();
    await Navigator.of(context).push(
      AppRoutes.zoom<void>(
        QuizScreen(subject: subject, questionCount: _questionCount),
      ),
    );
  }

  Future<void> _askExplanation(Exam exam) async {
    final TextEditingController controller = TextEditingController();
    final AppPalette p = context.palette;

    final String? topic = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext sheetContext) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
        ),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppRadius.xxl),
            ),
            border: Border.all(color: p.border),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: p.borderStrong,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const Gap(AppSpacing.lg),
              Text(
                'What should I explain?',
                style: Theme.of(sheetContext).textTheme.headlineSmall,
              ),
              const Gap(AppSpacing.xs),
              Text(
                'A topic, a definition, or a question you got wrong.',
                style: Theme.of(sheetContext)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: p.textSecondary),
              ),
              const Gap(AppSpacing.md),
              TextField(
                controller: controller,
                autofocus: true,
                maxLines: 3,
                minLines: 1,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  hintText: 'e.g. Why does a competitive inhibitor raise Km?',
                ),
              ),
              const Gap(AppSpacing.md),
              PrimaryButton(
                label: 'Explain',
                icon: Icons.auto_awesome,
                onPressed: () =>
                    Navigator.of(sheetContext).pop(controller.text.trim()),
              ),
              const Gap(AppSpacing.sm),
            ],
          ),
        ),
      ),
    );

    controller.dispose();
    if (topic == null || topic.isEmpty || !mounted) return;

    await _showExplanation(exam, topic);
  }

  Future<void> _showExplanation(Exam exam, String topic) async {
    final AppController app = context.read<AppController>();
    final bool isPro = context.read<SubscriptionController>().isPro;
    final AppPalette p = context.palette;

    // Optimistically open the sheet with a loading state so the tap feels
    // instant, then fill it in.
    final Future<String> pending = app.ai
        .explainAnswer(
          ExplainRequest(
            subject: exam.subjects.isEmpty ? exam.name : exam.subjects.first.name,
            question: topic,
            correctAnswer: topic,
          ),
        )
        .then((String text) async {
      if (!isPro) await app.usage.record(AiFeature.explanation);
      return text;
    });

    if (!mounted) return;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext sheetContext) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.5,
        maxChildSize: 0.9,
        builder: (BuildContext c, ScrollController scroll) => Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppRadius.xxl),
            ),
            border: Border.all(color: p.border),
          ),
          child: FutureBuilder<String>(
            future: pending,
            builder: (BuildContext c, AsyncSnapshot<String> snap) {
              if (snap.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snap.hasError) {
                return ErrorNotice(
                  message: snap.error is AiException
                      ? (snap.error! as AiException).message
                      : 'Could not generate an explanation.',
                );
              }
              return ListView(
                controller: scroll,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Icon(Icons.auto_awesome, size: 18, color: p.accentSoft),
                      const Gap.h(8),
                      Expanded(
                        child: Text(
                          topic,
                          style: Theme.of(c).textTheme.titleLarge,
                        ),
                      ),
                    ],
                  ),
                  const Gap(AppSpacing.md),
                  Text(
                    snap.data ?? '',
                    style: Theme.of(c)
                        .textTheme
                        .bodyLarge
                        ?.copyWith(color: p.textSecondary, height: 1.65),
                  ),
                  const Gap(AppSpacing.lg),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------

class _AiActionCard extends StatelessWidget {
  const _AiActionCard({
    required this.icon,
    required this.accentIndex,
    required this.title,
    required this.description,
    required this.allowance,
    required this.enabled,
    required this.actionLabel,
    required this.onAction,
    required this.onLocked,
  });

  final IconData icon;
  final int accentIndex;
  final String title;
  final String description;
  final String allowance;
  final bool enabled;
  final String actionLabel;
  final VoidCallback onAction;
  final VoidCallback onLocked;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Color accent = p.subjectColor(accentIndex);

    return GlassCard(
      accent: enabled ? accent : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: <Color>[
                      accent.withOpacity(0.28),
                      accent.withOpacity(0.10),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: accent.withOpacity(0.24)),
                ),
                child: Icon(icon, color: accent, size: 21),
              ),
              const Gap.h(12),
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(color: p.textPrimary),
                ),
              ),
              Pill(
                label: allowance,
                color: enabled ? p.textTertiary : p.warning,
                dense: true,
              ),
            ],
          ),
          const Gap(AppSpacing.sm),
          Text(
            description,
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: p.textSecondary, height: 1.5),
          ),
          const Gap(AppSpacing.md),
          PrimaryButton(
            label: enabled ? actionLabel : 'Daily limit reached — Get Pro',
            icon: enabled ? null : Icons.lock_outline_rounded,
            accent: enabled ? accent : null,
            variant: enabled ? ButtonVariant.primary : ButtonVariant.secondary,
            size: ButtonSize.medium,
            onPressed: enabled ? onAction : onLocked,
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------

class _QuizBuilder extends StatelessWidget {
  const _QuizBuilder({
    required this.exam,
    required this.selectedSubjectId,
    required this.questionCount,
    required this.allowance,
    required this.canGenerate,
    required this.onSubjectChanged,
    required this.onCountChanged,
    required this.onStart,
    required this.onLocked,
  });

  final Exam exam;
  final String? selectedSubjectId;
  final int questionCount;
  final String allowance;
  final bool canGenerate;
  final ValueChanged<String> onSubjectChanged;
  final ValueChanged<int> onCountChanged;
  final VoidCallback onStart;
  final VoidCallback onLocked;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Subject active = exam.subjects.firstWhere(
      (Subject s) => s.id == selectedSubjectId,
      orElse: () => exam.subjects.first,
    );
    final Color accent = p.subjectColor(active.accentIndex);

    return GlassCard(
      accent: accent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: <Color>[
                      accent.withOpacity(0.28),
                      accent.withOpacity(0.10),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: accent.withOpacity(0.24)),
                ),
                child: Icon(Icons.quiz_rounded, color: accent, size: 21),
              ),
              const Gap.h(12),
              Expanded(
                child: Text(
                  'Generate a quiz',
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(color: p.textPrimary),
                ),
              ),
              Pill(
                label: allowance,
                color: canGenerate ? p.textTertiary : p.warning,
                dense: true,
              ),
            ],
          ),
          const Gap(AppSpacing.md),
          Text(
            'SUBJECT',
            style: Theme.of(context)
                .textTheme
                .labelSmall
                ?.copyWith(color: p.textTertiary),
          ),
          const Gap(AppSpacing.xs),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: exam.subjects.map((Subject s) {
              final bool selected = s.id == active.id;
              final Color c = p.subjectColor(s.accentIndex);
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  Haptics.selection();
                  onSubjectChanged(s.id);
                },
                child: AnimatedContainer(
                  duration: AppDuration.fast,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: selected ? c.withOpacity(0.16) : p.surfaceAlt,
                    borderRadius: AppRadius.chip,
                    border: Border.all(
                      color: selected ? c.withOpacity(0.5) : p.border,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        SubjectIcons.forName(s.name),
                        size: 14,
                        color: selected ? c : p.textTertiary,
                      ),
                      const Gap.h(6),
                      Text(
                        s.name,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w500,
                          color: selected ? p.textPrimary : p.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          const Gap(AppSpacing.md),
          Row(
            children: <Widget>[
              Text(
                'QUESTIONS',
                style: Theme.of(context)
                    .textTheme
                    .labelSmall
                    ?.copyWith(color: p.textTertiary),
              ),
              const Spacer(),
              ...<int>[5, 10, 15].map((int n) {
                final bool selected = n == questionCount;
                return Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      Haptics.selection();
                      onCountChanged(n);
                    },
                    child: AnimatedContainer(
                      duration: AppDuration.fast,
                      width: 40,
                      height: 32,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: selected ? accent.withOpacity(0.18) : p.surfaceAlt,
                        borderRadius: AppRadius.chip,
                        border: Border.all(
                          color: selected ? accent.withOpacity(0.5) : p.border,
                        ),
                      ),
                      child: Text(
                        '$n',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: selected ? p.textPrimary : p.textSecondary,
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
          const Gap(AppSpacing.md),
          PrimaryButton(
            label: canGenerate
                ? 'Start ${active.name} quiz'
                : 'Daily limit reached — Get Pro',
            icon: canGenerate ? Icons.play_arrow_rounded : Icons.lock_outline_rounded,
            accent: canGenerate ? accent : null,
            variant:
                canGenerate ? ButtonVariant.primary : ButtonVariant.secondary,
            size: ButtonSize.medium,
            onPressed: canGenerate ? onStart : onLocked,
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------

class _ProviderNote extends StatelessWidget {
  const _ProviderNote({required this.providerLabel});

  final String providerLabel;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Row(
      children: <Widget>[
        Icon(Icons.shield_outlined, size: 14, color: p.textTertiary),
        const Gap.h(8),
        Expanded(
          child: Text(
            'Generated by $providerLabel. Everything is validated before it '
            'reaches you, and your notes never leave your device.',
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: p.textTertiary, fontSize: 11.5),
          ),
        ),
      ],
    );
  }
}
