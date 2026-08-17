import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/models/exam.dart';
import '../../core/models/subject.dart';
import '../../core/models/user_profile.dart';
import '../../core/services/haptics.dart';
import '../../core/state/app_controller.dart';
import '../../core/state/subscription_controller.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/date_x.dart';
import '../../widgets/app_scaffold.dart';
import '../../widgets/entrance.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/page_transitions.dart';
import '../../widgets/premium_card.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/progress_ring.dart';
import '../../widgets/section_header.dart';
import '../exam/exam_setup_screen.dart';
import '../shell/root_shell.dart';
import '../subscription/premium_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppController app = context.watch<AppController>();
    final SubscriptionController subs = context.watch<SubscriptionController>();
    final UserProfile profile = app.profile;
    final Exam? exam = app.activeExam;

    return AppScaffold(
      padded: false,
      title: 'Profile',
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.gutter(context),
          AppSpacing.xs,
          AppSpacing.gutter(context),
          shellBottomPadding(context),
        ),
        children: <Widget>[
          FadeSlideIn(child: _IdentityCard(profile: profile)),
          const Gap(AppSpacing.md),

          if (!subs.isPro)
            FadeSlideIn(
              delay: const Duration(milliseconds: 80),
              child: UpgradePromo(onTap: () => PremiumScreen.open(context)),
            )
          else
            FadeSlideIn(
              delay: const Duration(milliseconds: 80),
              child: _ProStatusCard(),
            ),
          const Gap(AppSpacing.lg),

          // --- Current exam -------------------------------------------
          const FadeSlideIn(
            delay: Duration(milliseconds: 140),
            child: SectionHeader(eyebrow: 'Studying', title: 'Your exam'),
          ),
          FadeSlideIn(
            delay: const Duration(milliseconds: 160),
            child: exam == null
                ? GlassCard(
                    onTap: () => Navigator.of(context)
                        .push(AppRoutes.fadeUp<void>(const ExamSetupScreen())),
                    child: Row(
                      children: <Widget>[
                        Icon(
                          Icons.add_circle_outline_rounded,
                          color: context.palette.accentSoft,
                        ),
                        const Gap.h(12),
                        Expanded(
                          child: Text(
                            'Set up your first exam',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                      ],
                    ),
                  )
                : _ExamCard(exam: exam),
          ),
          const Gap(AppSpacing.lg),

          // --- Settings ------------------------------------------------
          const FadeSlideIn(
            delay: Duration(milliseconds: 220),
            child: SectionHeader(
              eyebrow: 'Preferences',
              title: 'Settings',
            ),
          ),
          FadeSlideIn(
            delay: const Duration(milliseconds: 240),
            child: GlassCard(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              child: Column(
                children: <Widget>[
                  _GoalTile(profile: profile),
                  _Divider(),
                  _ThemeTile(profile: profile),
                  _Divider(),
                  _SwitchTile(
                    icon: Icons.notifications_none_rounded,
                    title: 'Study reminders',
                    subtitle: 'Nudge me before each session',
                    value: profile.notificationsEnabled,
                    onChanged: (bool v) => context
                        .read<AppController>()
                        .updateProfile(
                          profile.copyWith(notificationsEnabled: v),
                        ),
                  ),
                  _Divider(),
                  _SwitchTile(
                    icon: Icons.vibration_rounded,
                    title: 'Haptic feedback',
                    subtitle: 'Vibrate on taps and milestones',
                    value: profile.hapticsEnabled,
                    onChanged: (bool v) {
                      Haptics.enabled = v;
                      if (v) Haptics.light();
                      context.read<AppController>().updateProfile(
                            profile.copyWith(hapticsEnabled: v),
                          );
                    },
                  ),
                ],
              ),
            ),
          ),
          const Gap(AppSpacing.lg),

          // --- Subscription --------------------------------------------
          const FadeSlideIn(
            delay: Duration(milliseconds: 300),
            child: SectionHeader(
              eyebrow: 'Billing',
              title: 'Subscription',
            ),
          ),
          FadeSlideIn(
            delay: const Duration(milliseconds: 320),
            child: GlassCard(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              child: Column(
                children: <Widget>[
                  _ActionTile(
                    icon: subs.isPro
                        ? Icons.workspace_premium_rounded
                        : Icons.lock_open_rounded,
                    title: subs.isPro ? 'StudyFlow Pro' : 'Upgrade to Pro',
                    subtitle: subs.isPro
                        ? 'Active${subs.status.expiresAt != null ? ' · renews ${DateX.mediumDate(subs.status.expiresAt!)}' : ''}'
                        : 'Unlimited AI, no ads, multiple exams',
                    onTap: () => PremiumScreen.open(context),
                    // Long-press is a hidden developer affordance for reviewing
                    // both entitlement states without a Play Store account.
                    onLongPress: () async {
                      await context
                          .read<SubscriptionController>()
                          .debugTogglePro();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Debug: Pro ${subs.isPro ? 'disabled' : 'enabled'}',
                            ),
                          ),
                        );
                      }
                    },
                  ),
                  _Divider(),
                  _ActionTile(
                    icon: Icons.restore_rounded,
                    title: 'Restore purchases',
                    subtitle: 'Already subscribed on another device?',
                    onTap: () async {
                      final SubscriptionController s =
                          context.read<SubscriptionController>();
                      final ScaffoldMessengerState m =
                          ScaffoldMessenger.of(context);
                      await s.restore();
                      if (s.message != null) {
                        m.showSnackBar(SnackBar(content: Text(s.message!)));
                        s.clearMessage();
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
          const Gap(AppSpacing.lg),

          // --- About ----------------------------------------------------
          const FadeSlideIn(
            delay: Duration(milliseconds: 380),
            child: SectionHeader(eyebrow: 'App', title: 'About'),
          ),
          FadeSlideIn(
            delay: const Duration(milliseconds: 400),
            child: _DiagnosticsCard(),
          ),
          const Gap(AppSpacing.md),
          FadeSlideIn(
            delay: const Duration(milliseconds: 440),
            child: PrimaryButton(
              label: 'Reset all data',
              icon: Icons.delete_outline_rounded,
              variant: ButtonVariant.danger,
              size: ButtonSize.medium,
              onPressed: () => _confirmReset(context),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmReset(BuildContext context) async {
    final AppPalette p = context.palette;
    Haptics.warning();

    final bool? confirmed = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (BuildContext c) => Container(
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
            Icon(Icons.warning_amber_rounded, color: p.danger, size: 30),
            const Gap(AppSpacing.md),
            Text('Reset everything?',
                style: Theme.of(c).textTheme.headlineSmall),
            const Gap(AppSpacing.xs),
            Text(
              'This permanently deletes your exams, plans, study history, '
              'streak and XP from this device. It cannot be undone.',
              style: Theme.of(c)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: p.textSecondary, height: 1.55),
            ),
            const Gap(AppSpacing.lg),
            PrimaryButton(
              label: 'Delete everything',
              variant: ButtonVariant.danger,
              onPressed: () => Navigator.of(c).pop(true),
            ),
            const Gap(AppSpacing.xs),
            PrimaryButton(
              label: 'Cancel',
              variant: ButtonVariant.ghost,
              onPressed: () => Navigator.of(c).pop(false),
            ),
            const Gap(AppSpacing.sm),
          ],
        ),
      ),
    );

    if (confirmed != true || !context.mounted) return;
    await context.read<AppController>().resetAllData();
    if (context.mounted) ShellScope.maybeOf(context)?.goToTab(0);
  }
}

// ---------------------------------------------------------------------------

class _IdentityCard extends StatelessWidget {
  const _IdentityCard({required this.profile});

  final UserProfile profile;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;

    return GlassCard(
      glass: true,
      onTap: () => _editName(context),
      child: Row(
        children: <Widget>[
          ProgressRing(
            value: profile.levelProgress,
            size: 72,
            strokeWidth: 6,
            showLeadingDot: false,
            child: Center(
              child: Text(
                profile.avatarEmoji,
                style: const TextStyle(fontSize: 26),
              ),
            ),
          ),
          const Gap.h(AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Flexible(
                      child: Text(
                        profile.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context)
                            .textTheme
                            .headlineSmall
                            ?.copyWith(color: p.textPrimary),
                      ),
                    ),
                    const Gap.h(6),
                    Icon(Icons.edit_rounded, size: 13, color: p.textTertiary),
                  ],
                ),
                const Gap(3),
                Row(
                  children: <Widget>[
                    Pill(
                      label: 'Level ${profile.level}',
                      color: p.accentSoft,
                      dense: true,
                    ),
                    const Gap.h(6),
                    Flexible(
                      child: Text(
                        profile.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(color: p.textSecondary),
                      ),
                    ),
                  ],
                ),
                const Gap(AppSpacing.xs),
                Text(
                  '${profile.xpIntoLevel} / ${profile.xpForNextLevel} XP to level ${profile.level + 1}',
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: p.textTertiary, fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _editName(BuildContext context) async {
    final TextEditingController controller =
        TextEditingController(text: profile.name);
    final AppPalette p = context.palette;

    final String? name = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext c) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(c).viewInsets.bottom),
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
              Text('Your name', style: Theme.of(c).textTheme.headlineSmall),
              const Gap(AppSpacing.md),
              TextField(
                controller: controller,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(hintText: 'Student'),
                onSubmitted: (String v) => Navigator.of(c).pop(v.trim()),
              ),
              const Gap(AppSpacing.md),
              PrimaryButton(
                label: 'Save',
                onPressed: () => Navigator.of(c).pop(controller.text.trim()),
              ),
              const Gap(AppSpacing.sm),
            ],
          ),
        ),
      ),
    );

    controller.dispose();
    if (name == null || name.isEmpty || !context.mounted) return;
    await context
        .read<AppController>()
        .updateProfile(profile.copyWith(name: name));
  }
}

// ---------------------------------------------------------------------------

class _ProStatusCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return GlassCard(
      gradient: LinearGradient(
        colors: <Color>[
          p.accent.withOpacity(0.20),
          p.accentAlt.withOpacity(0.08),
        ],
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
      ),
      accent: p.accent,
      onTap: () => PremiumScreen.open(context),
      child: Row(
        children: <Widget>[
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              gradient: p.accentGradient,
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(
              Icons.workspace_premium_rounded,
              color: Colors.white,
              size: 20,
            ),
          ),
          const Gap.h(12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  'StudyFlow Pro',
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(color: p.textPrimary),
                ),
                Text(
                  'All limits removed',
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: p.textSecondary),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: p.textTertiary),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------

class _ExamCard extends StatelessWidget {
  const _ExamCard({required this.exam});

  final Exam exam;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;

    return GlassCard(
      onTap: () => Navigator.of(context)
          .push(AppRoutes.fadeUp<void>(ExamSetupScreen(existing: exam))),
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      exam.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context)
                          .textTheme
                          .titleLarge
                          ?.copyWith(color: p.textPrimary),
                    ),
                    const Gap(3),
                    Text(
                      '${DateX.mediumDate(exam.date)} · ${exam.daysRemaining} days left',
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: p.textSecondary),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: p.textTertiary),
            ],
          ),
          const Gap(AppSpacing.md),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: exam.subjects
                .map(
                  (Subject s) => Pill(
                    label: s.name,
                    color: p.subjectColor(s.accentIndex),
                    dense: true,
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------

class _GoalTile extends StatelessWidget {
  const _GoalTile({required this.profile});

  final UserProfile profile;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;

    return _TileShell(
      icon: Icons.flag_outlined,
      title: 'Daily study goal',
      subtitle: DateX.duration(profile.dailyGoalMinutes),
      trailing: SizedBox(
        width: 132,
        child: Slider(
          value: (profile.dailyGoalMinutes / 60).clamp(0.5, 10),
          min: 0.5,
          max: 10,
          divisions: 19,
          onChanged: (double v) => context
              .read<AppController>()
              .setDailyGoal((v * 60).round()),
        ),
      ),
      color: p.accentSoft,
    );
  }
}

class _ThemeTile extends StatelessWidget {
  const _ThemeTile({required this.profile});

  final UserProfile profile;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;

    const Map<ThemeMode, IconData> icons = <ThemeMode, IconData>{
      ThemeMode.light: Icons.light_mode_rounded,
      ThemeMode.dark: Icons.dark_mode_rounded,
      ThemeMode.system: Icons.brightness_auto_rounded,
    };

    return _TileShell(
      icon: Icons.palette_outlined,
      title: 'Appearance',
      subtitle: switch (profile.themeMode) {
        ThemeMode.light => 'Light',
        ThemeMode.dark => 'Dark',
        ThemeMode.system => 'Match system',
      },
      color: p.subjectColor(6),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: ThemeMode.values.map((ThemeMode mode) {
          final bool active = mode == profile.themeMode;
          return Padding(
            padding: const EdgeInsets.only(left: 5),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                Haptics.selection();
                context.read<AppController>().setThemeMode(mode);
              },
              child: AnimatedContainer(
                duration: AppDuration.fast,
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: active ? p.accent.withOpacity(0.18) : p.surfaceAlt,
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(
                    color: active ? p.accent.withOpacity(0.5) : p.border,
                  ),
                ),
                child: Icon(
                  icons[mode],
                  size: 16,
                  color: active ? p.accentSoft : p.textTertiary,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _SwitchTile extends StatelessWidget {
  const _SwitchTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return _TileShell(
      icon: icon,
      title: title,
      subtitle: subtitle,
      color: context.palette.subjectColor(3),
      trailing: Switch(value: value, onChanged: onChanged),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.onLongPress,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        Haptics.selection();
        onTap();
      },
      onLongPress: onLongPress,
      child: _TileShell(
        icon: icon,
        title: title,
        subtitle: subtitle,
        color: p.accentSoft,
        trailing: Icon(Icons.chevron_right_rounded, color: p.textTertiary),
      ),
    );
  }
}

class _TileShell extends StatelessWidget {
  const _TileShell({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, size: 17, color: color),
          ),
          const Gap.h(12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context)
                      .textTheme
                      .titleSmall
                      ?.copyWith(color: p.textPrimary),
                ),
                const Gap(1),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: p.textTertiary, fontSize: 11.5),
                ),
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        child: Divider(height: 1, color: context.palette.border),
      );
}

// ---------------------------------------------------------------------------

class _DiagnosticsCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Map<String, String> diagnostics =
        context.read<AppController>().services.diagnostics;

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(
                'StudyFlow AI',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(color: p.textPrimary),
              ),
              const Gap.h(8),
              const Pill(label: 'v1.0.0', dense: true),
            ],
          ),
          const Gap(AppSpacing.md),
          ...diagnostics.entries.map(
            (MapEntry<String, String> e) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      e.key,
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: p.textTertiary),
                    ),
                  ),
                  Text(
                    e.value,
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: p.textSecondary),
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
