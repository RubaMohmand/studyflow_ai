import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/models/exam.dart';
import '../../core/models/subject.dart';
import '../../core/services/haptics.dart';
import '../../core/state/app_controller.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/date_x.dart';
import '../../widgets/app_scaffold.dart';
import '../../widgets/entrance.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/page_transitions.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/section_header.dart';
import '../../widgets/subject_card.dart';
import '../planner/plan_generation_screen.dart';

/// Exam setup / edit.
///
/// Kept to one screen with large targets and no modal steps: the whole point
/// of the product is that a plan is 30 seconds away.
class ExamSetupScreen extends StatefulWidget {
  const ExamSetupScreen({
    super.key,
    this.existing,
    this.presetType,
    this.presetDailyMinutes,
    this.isFirstRun = false,
  });

  final Exam? existing;
  final String? presetType;
  final int? presetDailyMinutes;
  final bool isFirstRun;

  @override
  State<ExamSetupScreen> createState() => _ExamSetupScreenState();
}

class _ExamSetupScreenState extends State<ExamSetupScreen> {
  late final TextEditingController _nameController;
  final TextEditingController _subjectController = TextEditingController();
  final FocusNode _subjectFocus = FocusNode();

  late String _type;
  late DateTime _date;
  late List<Subject> _subjects;
  late double _hours;
  late StudyIntensity _intensity;

  String? _nameError;
  String? _subjectError;

  @override
  void initState() {
    super.initState();
    final Exam? e = widget.existing;

    _type = e?.type ?? widget.presetType ?? 'Other';
    _nameController = TextEditingController(
      text: e?.name ?? (_type == 'Other' ? '' : _type),
    );
    _date = e?.date ??
        DateTime.now().add(
          Duration(days: ExamPresets.defaultLeadDays(_type)),
        );
    _subjects = e != null
        ? List<Subject>.from(e.subjects)
        : _seedSubjects(_type);
    _hours = (e?.dailyMinutes ?? widget.presetDailyMinutes ?? 180) / 60;
    _intensity = e?.intensity ?? StudyIntensity.balanced;
  }

  static List<Subject> _seedSubjects(String type) {
    final List<String> names = ExamPresets.subjectsFor(type);
    return List<Subject>.generate(
      names.length,
      (int i) => Subject.create(names[i], accentIndex: i),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _subjectController.dispose();
    _subjectFocus.dispose();
    super.dispose();
  }

  bool get _isValid =>
      _nameController.text.trim().isNotEmpty && _subjects.isNotEmpty;

  void _addSubject() {
    final String raw = _subjectController.text.trim();
    if (raw.isEmpty) return;

    final bool duplicate = _subjects.any(
      (Subject s) => s.name.toLowerCase() == raw.toLowerCase(),
    );
    if (duplicate) {
      setState(() => _subjectError = 'You already added $raw');
      Haptics.warning();
      return;
    }
    if (_subjects.length >= 12) {
      setState(() => _subjectError = 'Twelve subjects is plenty — trim first');
      Haptics.warning();
      return;
    }

    Haptics.light();
    setState(() {
      _subjects = <Subject>[
        ..._subjects,
        Subject.create(raw, accentIndex: _subjects.length),
      ];
      _subjectController.clear();
      _subjectError = null;
    });
    _subjectFocus.requestFocus();
  }

  void _removeSubject(Subject subject) {
    setState(() {
      _subjects = _subjects.where((Subject s) => s.id != subject.id).toList();
    });
  }

  void _setDifficulty(Subject subject, SubjectDifficulty difficulty) {
    setState(() {
      _subjects = _subjects
          .map((Subject s) =>
              s.id == subject.id ? s.copyWith(difficulty: difficulty) : s)
          .toList();
    });
  }

  Future<void> _pickDate() async {
    final DateTime now = DateTime.now();
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _date.isBefore(now) ? now : _date,
      firstDate: DateX.dayStart(now),
      lastDate: now.add(const Duration(days: 730)),
      helpText: 'When is your exam?',
    );
    if (picked != null) {
      Haptics.selection();
      setState(() => _date = picked);
    }
  }

  Future<void> _submit() async {
    final String name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _nameError = 'Give your exam a name');
      Haptics.warning();
      return;
    }
    if (_subjects.isEmpty) {
      setState(() => _subjectError = 'Add at least one subject');
      Haptics.warning();
      return;
    }

    final AppController app = context.read<AppController>();

    final Exam exam = widget.existing != null
        ? widget.existing!.copyWith(
            name: name,
            type: _type,
            date: DateX.dayStart(_date),
            subjects: _subjects,
            dailyMinutes: (_hours * 60).round(),
            intensity: _intensity,
          )
        : Exam.create(
            name: name,
            type: _type,
            date: _date,
            subjects: _subjects,
            dailyMinutes: (_hours * 60).round(),
            intensity: _intensity,
          );

    await app.saveExam(exam);
    if (!mounted) return;

    Navigator.of(context).pushReplacement(
      AppRoutes.zoom<void>(
        PlanGenerationScreen(exam: exam, isFirstRun: widget.isFirstRun),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final int days = DateX.daysBetween(DateTime.now(), _date);

    return AppScaffold(
      title: widget.existing == null ? 'Set up your exam' : 'Edit exam',
      subtitle: 'This is everything the planner needs',
      leading: widget.isFirstRun ? null : const BackCircleButton(),
      padded: false,
      child: Column(
        children: <Widget>[
          Expanded(
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.gutter(context),
                AppSpacing.xs,
                AppSpacing.gutter(context),
                AppSpacing.md,
              ),
              children: <Widget>[
                // --- Name -------------------------------------------------
                FadeSlideIn(
                  child: _Field(
                    label: 'Exam name',
                    error: _nameError,
                    child: TextField(
                      controller: _nameController,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      style: Theme.of(context).textTheme.bodyLarge,
                      decoration: const InputDecoration(
                        hintText: 'e.g. MDCAT 2026',
                      ),
                      onChanged: (String v) {
                        if (_nameError != null) {
                          setState(() => _nameError = null);
                        }
                      },
                    ),
                  ),
                ),
                const Gap(AppSpacing.md),

                // --- Type -------------------------------------------------
                FadeSlideIn(
                  delay: const Duration(milliseconds: 60),
                  child: _Field(
                    label: 'Exam type',
                    child: SizedBox(
                      height: 38,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: ExamPresets.types.length,
                        separatorBuilder: (_, __) => const Gap.h(8),
                        itemBuilder: (BuildContext context, int i) {
                          final String t = ExamPresets.types[i];
                          final bool active = t == _type;
                          return GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () {
                              Haptics.selection();
                              setState(() {
                                _type = t;
                                if (_nameController.text.trim().isEmpty ||
                                    ExamPresets.types
                                        .contains(_nameController.text.trim())) {
                                  _nameController.text =
                                      t == 'Other' ? '' : t;
                                }
                                if (widget.existing == null) {
                                  _subjects = _seedSubjects(t);
                                }
                              });
                            },
                            child: AnimatedContainer(
                              duration: AppDuration.fast,
                              alignment: Alignment.center,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              decoration: BoxDecoration(
                                gradient: active ? p.accentGradientSoft : null,
                                color: active ? null : p.surface,
                                borderRadius: AppRadius.chip,
                                border: Border.all(
                                  color: active
                                      ? p.accent.withOpacity(0.5)
                                      : p.border,
                                ),
                              ),
                              child: Text(
                                t,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: active
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: active
                                      ? p.textPrimary
                                      : p.textSecondary,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
                const Gap(AppSpacing.md),

                // --- Date -------------------------------------------------
                FadeSlideIn(
                  delay: const Duration(milliseconds: 120),
                  child: _Field(
                    label: 'Exam date',
                    child: GlassCard(
                      onTap: _pickDate,
                      padding: const EdgeInsets.all(AppSpacing.md),
                      borderRadius: AppRadius.inner,
                      elevated: false,
                      child: Row(
                        children: <Widget>[
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              gradient: p.accentGradientSoft,
                              borderRadius: BorderRadius.circular(13),
                            ),
                            child: Icon(
                              Icons.event_rounded,
                              size: 19,
                              color: p.accentSoft,
                            ),
                          ),
                          const Gap.h(12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Text(
                                  DateX.mediumDate(_date),
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(color: p.textPrimary),
                                ),
                                const Gap(2),
                                Text(
                                  days <= 0
                                      ? 'Today — good luck'
                                      : '$days ${days == 1 ? 'day' : 'days'} from now',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(color: p.textTertiary),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: p.textTertiary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const Gap(AppSpacing.lg),

                // --- Subjects ---------------------------------------------
                FadeSlideIn(
                  delay: const Duration(milliseconds: 180),
                  child: SectionHeader(
                    title: 'Subjects',
                    eyebrow: '${_subjects.length} added',
                  ),
                ),
                FadeSlideIn(
                  delay: const Duration(milliseconds: 200),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: TextField(
                          controller: _subjectController,
                          focusNode: _subjectFocus,
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => _addSubject(),
                          style: Theme.of(context).textTheme.bodyLarge,
                          decoration: const InputDecoration(
                            hintText: 'Add a subject',
                            prefixIcon: Icon(Icons.add_rounded, size: 20),
                          ),
                          onChanged: (_) {
                            if (_subjectError != null) {
                              setState(() => _subjectError = null);
                            }
                          },
                        ),
                      ),
                      const Gap.h(AppSpacing.xs),
                      PrimaryButton(
                        label: 'Add',
                        onPressed: _addSubject,
                        size: ButtonSize.medium,
                        expand: false,
                        variant: ButtonVariant.secondary,
                      ),
                    ],
                  ),
                ),
                if (_subjectError != null) ...<Widget>[
                  const Gap(6),
                  Text(
                    _subjectError!,
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: p.danger),
                  ),
                ],
                const Gap(AppSpacing.sm),
                if (_subjects.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.lg,
                    ),
                    child: Text(
                      'No subjects yet. Add the ones you actually need to '
                      'revise — the planner weights them by difficulty.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: p.textTertiary),
                    ),
                  )
                else
                  ...List<Widget>.generate(_subjects.length, (int i) {
                    final Subject s = _subjects[i];
                    return Padding(
                      key: ValueKey<String>(s.id),
                      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                      child: FadeSlideIn.staggered(
                        index: i,
                        offset: 12,
                        child: SubjectCard(
                          subject: s,
                          onRemove: () => _removeSubject(s),
                          onDifficultyChanged: (SubjectDifficulty d) =>
                              _setDifficulty(s, d),
                        ),
                      ),
                    );
                  }),

                const Gap(AppSpacing.lg),

                // --- Intensity --------------------------------------------
                FadeSlideIn(
                  delay: const Duration(milliseconds: 240),
                  child: _Field(
                    label: 'Difficulty',
                    child: Row(
                      children: StudyIntensity.values.map((StudyIntensity v) {
                        final bool active = v == _intensity;
                        return Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(
                              right: v == StudyIntensity.values.last ? 0 : 8,
                            ),
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () {
                                Haptics.selection();
                                setState(() => _intensity = v);
                              },
                              child: AnimatedContainer(
                                duration: AppDuration.fast,
                                padding: const EdgeInsets.symmetric(
                                  vertical: AppSpacing.sm,
                                  horizontal: AppSpacing.xs,
                                ),
                                decoration: BoxDecoration(
                                  gradient:
                                      active ? p.accentGradientSoft : null,
                                  color: active ? null : p.surface,
                                  borderRadius: AppRadius.inner,
                                  border: Border.all(
                                    color: active
                                        ? p.accent.withOpacity(0.5)
                                        : p.border,
                                  ),
                                ),
                                child: Column(
                                  children: <Widget>[
                                    Text(
                                      v.label,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: active
                                            ? p.textPrimary
                                            : p.textSecondary,
                                      ),
                                    ),
                                    const Gap(2),
                                    Text(
                                      '${v.blockMinutes}m blocks',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        color: p.textTertiary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
                const Gap(AppSpacing.md),

                // --- Daily time -------------------------------------------
                FadeSlideIn(
                  delay: const Duration(milliseconds: 300),
                  child: _Field(
                    label: 'Daily study time',
                    trailing: Text(
                      DateX.duration((_hours * 60).round()),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: p.accentSoft,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    child: Slider(
                      value: _hours,
                      min: 0.5,
                      max: 10,
                      divisions: 19,
                      onChanged: (double v) {
                        if (v != _hours) Haptics.selection();
                        setState(() => _hours = v);
                      },
                    ),
                  ),
                ),
                const Gap(AppSpacing.md),
              ],
            ),
          ),

          // --- CTA ------------------------------------------------------
          Container(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.gutter(context),
              AppSpacing.sm,
              AppSpacing.gutter(context),
              MediaQuery.of(context).padding.bottom + AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: p.background.withOpacity(0.92),
              border: Border(top: BorderSide(color: p.border)),
            ),
            child: PrimaryButton(
              label: widget.existing == null ? 'Build My Plan' : 'Rebuild Plan',
              icon: Icons.auto_awesome,
              onPressed: _isValid ? _submit : null,
            ),
          ),
        ],
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.label,
    required this.child,
    this.error,
    this.trailing,
  });

  final String label;
  final Widget child;
  final String? error;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Text(
              label.toUpperCase(),
              style: Theme.of(context)
                  .textTheme
                  .labelSmall
                  ?.copyWith(color: p.textTertiary),
            ),
            const Spacer(),
            if (trailing != null) trailing!,
          ],
        ),
        const Gap(AppSpacing.xs),
        child,
        if (error != null) ...<Widget>[
          const Gap(6),
          Text(
            error!,
            style:
                Theme.of(context).textTheme.bodySmall?.copyWith(color: p.danger),
          ),
        ],
      ],
    );
  }
}
