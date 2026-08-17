import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/models/exam.dart';
import '../../core/services/haptics.dart';
import '../../core/state/app_controller.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/date_x.dart';
import '../../widgets/entrance.dart';
import '../../widgets/gradient_background.dart';
import '../../widgets/logo.dart';
import '../../widgets/page_transitions.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/progress_ring.dart';
import '../../widgets/subject_card.dart';
import '../exam/exam_setup_screen.dart';
import '../shell/root_shell.dart';

/// Four-page onboarding. Each page is a separate widget so its entry
/// animations restart when it becomes visible.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pages = PageController();

  int _index = 0;
  String _examType = '';
  double _hours = 3;

  static const int _pageCount = 4;

  bool get _canAdvance => _index != 1 || _examType.isNotEmpty;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _next() {
    if (_index < _pageCount - 1) {
      Haptics.selection();
      _pages.nextPage(
        duration: const Duration(milliseconds: 420),
        curve: AppCurves.emphasized,
      );
    } else {
      _finish();
    }
  }

  Future<void> _finish() async {
    final AppController controller = context.read<AppController>();
    await controller.completeOnboarding(
      examType: _examType.isEmpty ? 'Other' : _examType,
      dailyMinutes: (_hours * 60).round(),
    );
    if (!mounted) return;

    // Straight into exam setup, prefilled from the onboarding answers — the
    // user should reach a plan in well under 30 seconds.
    Navigator.of(context).pushReplacement(
      AppRoutes.fadeUp(
        ExamSetupScreen(
          presetType: _examType.isEmpty ? 'Other' : _examType,
          presetDailyMinutes: (_hours * 60).round(),
          isFirstRun: true,
        ),
      ),
    );
  }

  Future<void> _skip() async {
    await context.read<AppController>().completeOnboarding(
          examType: 'Other',
          dailyMinutes: (_hours * 60).round(),
        );
    if (!mounted) return;
    Navigator.of(context).pushReplacement(AppRoutes.fade(const RootShell()));
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;

    return Scaffold(
      backgroundColor: p.background,
      body: GradientBackground(
        showParticles: true,
        intensity: 1.15,
        child: SafeArea(
          child: Column(
            children: <Widget>[
              // Header: progress dots + skip.
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: AppSpacing.gutter(context),
                  vertical: AppSpacing.sm,
                ),
                child: Row(
                  children: <Widget>[
                    const StudyFlowLogo(size: 30, progress: 1, glow: false),
                    const Gap.h(10),
                    const StudyFlowWordmark(fontSize: 17),
                    const Spacer(),
                    if (_index < _pageCount - 1)
                      TextButton(
                        onPressed: _skip,
                        child: Text(
                          'Skip',
                          style: TextStyle(
                            color: p.textTertiary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: PageView(
                  controller: _pages,
                  onPageChanged: (int i) => setState(() => _index = i),
                  children: <Widget>[
                    const _WelcomePage(),
                    _ExamTypePage(
                      selected: _examType,
                      onSelected: (String t) => setState(() => _examType = t),
                    ),
                    _HoursPage(
                      hours: _hours,
                      onChanged: (double h) => setState(() => _hours = h),
                    ),
                    _ReadyPage(
                      examType: _examType.isEmpty ? 'your exam' : _examType,
                      hours: _hours,
                    ),
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.gutter(context),
                  AppSpacing.md,
                  AppSpacing.gutter(context),
                  AppSpacing.lg,
                ),
                child: Column(
                  children: <Widget>[
                    _Dots(count: _pageCount, index: _index),
                    const Gap(AppSpacing.md),
                    PrimaryButton(
                      label: _index == _pageCount - 1
                          ? 'Build My Plan'
                          : 'Continue',
                      trailingIcon: _index == _pageCount - 1
                          ? Icons.auto_awesome
                          : Icons.arrow_forward_rounded,
                      onPressed: _canAdvance ? _next : null,
                    ),
                    if (_index == 1 && _examType.isEmpty) ...<Widget>[
                      const Gap(AppSpacing.xs),
                      Text(
                        'Pick one to continue',
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(color: p.textTertiary),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.index});

  final int count;
  final int index;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List<Widget>.generate(count, (int i) {
        final bool active = i == index;
        return AnimatedContainer(
          duration: AppDuration.medium,
          curve: AppCurves.emphasized,
          margin: const EdgeInsets.symmetric(horizontal: 3),
          height: 6,
          width: active ? 22 : 6,
          decoration: BoxDecoration(
            gradient: active ? p.accentGradient : null,
            color: active ? null : p.borderStrong,
            borderRadius: BorderRadius.circular(3),
          ),
        );
      }),
    );
  }
}

// ---------------------------------------------------------------------------
// Page 1
// ---------------------------------------------------------------------------

class _WelcomePage extends StatelessWidget {
  const _WelcomePage();

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final TextStyle? style = Theme.of(context).textTheme.displayLarge;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: AppSpacing.gutter(context)),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          FadeSlideIn(
            delay: const Duration(milliseconds: 80),
            child: Text('Your exam.', style: style),
          ),
          FadeSlideIn(
            delay: const Duration(milliseconds: 220),
            child: Text('Your plan.', style: style),
          ),
          FadeSlideIn(
            delay: const Duration(milliseconds: 360),
            child: ShaderMask(
              shaderCallback: (Rect bounds) =>
                  p.accentGradient.createShader(bounds),
              child: Text(
                'Your pace.',
                style: style?.copyWith(color: Colors.white),
              ),
            ),
          ),
          const Gap(AppSpacing.lg),
          FadeSlideIn(
            delay: const Duration(milliseconds: 520),
            child: Text(
              'Answer three quick questions and StudyFlow builds a day-by-day '
              'schedule that fits the time you actually have.',
              style: Theme.of(context)
                  .textTheme
                  .bodyLarge
                  ?.copyWith(color: p.textSecondary, height: 1.6),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Page 2
// ---------------------------------------------------------------------------

class _ExamTypePage extends StatelessWidget {
  const _ExamTypePage({required this.selected, required this.onSelected});

  final String selected;
  final ValueChanged<String> onSelected;

  static const Map<String, IconData> _icons = <String, IconData>{
    'MDCAT': Icons.medical_services_rounded,
    'ECAT': Icons.engineering_rounded,
    'FSC': Icons.school_rounded,
    'University': Icons.account_balance_rounded,
    'IELTS': Icons.translate_rounded,
    'CSS': Icons.gavel_rounded,
    'Other': Icons.more_horiz_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;

    return ListView(
      padding: EdgeInsets.symmetric(
        horizontal: AppSpacing.gutter(context),
        vertical: AppSpacing.md,
      ),
      children: <Widget>[
        FadeSlideIn(
          child: Text(
            'What are you\npreparing for?',
            style: Theme.of(context).textTheme.displaySmall,
          ),
        ),
        const Gap(AppSpacing.xs),
        FadeSlideIn(
          delay: const Duration(milliseconds: 90),
          child: Text(
            'This sets your starting subjects — you can change everything next.',
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(color: p.textSecondary),
          ),
        ),
        const Gap(AppSpacing.lg),
        ...List<Widget>.generate(ExamPresets.types.length, (int i) {
          final String type = ExamPresets.types[i];
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs + 2),
            child: FadeSlideIn.staggered(
              index: i,
              child: ChoiceChipTile(
                label: type,
                icon: _icons[type],
                accentIndex: i,
                selected: selected == type,
                subtitle: type == 'Other'
                    ? 'Set up your own subjects'
                    : ExamPresets.subjectsFor(type).take(3).join(' · '),
                onTap: () => onSelected(type),
              ),
            ),
          );
        }),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Page 3
// ---------------------------------------------------------------------------

class _HoursPage extends StatelessWidget {
  const _HoursPage({required this.hours, required this.onChanged});

  final double hours;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final int minutes = (hours * 60).round();

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: AppSpacing.gutter(context)),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          FadeSlideIn(
            child: Text(
              'How much time\ncan you study?',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.displaySmall,
            ),
          ),
          const Gap(AppSpacing.xl),
          FadeSlideIn(
            delay: const Duration(milliseconds: 120),
            scaleFrom: 0.9,
            child: ProgressRing(
              value: hours / 8,
              size: 190,
              strokeWidth: 14,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    hours == hours.roundToDouble()
                        ? '${hours.round()}'
                        : hours.toStringAsFixed(1),
                    style: Theme.of(context)
                        .textTheme
                        .displayLarge
                        ?.copyWith(fontSize: 56),
                  ),
                  Text(
                    hours == 1 ? 'hour a day' : 'hours a day',
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(color: p.textSecondary),
                  ),
                ],
              ),
            ),
          ),
          const Gap(AppSpacing.xl),
          FadeSlideIn(
            delay: const Duration(milliseconds: 220),
            child: Column(
              children: <Widget>[
                Slider(
                  value: hours,
                  min: 1,
                  max: 8,
                  divisions: 14,
                  onChanged: (double v) {
                    if (v != hours) Haptics.selection();
                    onChanged(v);
                  },
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Text(
                      '1 hour',
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: p.textTertiary),
                    ),
                    Text(
                      '8 hours',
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
          const Gap(AppSpacing.lg),
          FadeSlideIn(
            delay: const Duration(milliseconds: 300),
            child: Text(
              'Roughly ${DateX.duration(minutes)} a day — about '
              '${DateX.duration(minutes * 7)} a week.',
              textAlign: TextAlign.center,
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: p.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Page 4
// ---------------------------------------------------------------------------

class _ReadyPage extends StatelessWidget {
  const _ReadyPage({required this.examType, required this.hours});

  final String examType;
  final double hours;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: AppSpacing.gutter(context)),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          const FadeSlideIn(
            scaleFrom: 0.8,
            child: StudyFlowLogo(size: 96, progress: 1),
          ),
          const Gap(AppSpacing.xl),
          FadeSlideIn(
            delay: const Duration(milliseconds: 140),
            child: Text(
              'Your personalized\nplan is ready.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.displaySmall,
            ),
          ),
          const Gap(AppSpacing.md),
          FadeSlideIn(
            delay: const Duration(milliseconds: 240),
            child: Text(
              'Add your exam date and subjects, and StudyFlow will schedule '
              '$examType around ${DateX.duration((hours * 60).round())} a day.',
              textAlign: TextAlign.center,
              style: Theme.of(context)
                  .textTheme
                  .bodyLarge
                  ?.copyWith(color: p.textSecondary, height: 1.6),
            ),
          ),
        ],
      ),
    );
  }
}
