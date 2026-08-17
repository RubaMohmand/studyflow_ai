import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/services/haptics.dart';
import '../../core/services/subscription/subscription_service.dart';
import '../../core/state/subscription_controller.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_spacing.dart';
import '../../widgets/app_scaffold.dart';
import '../../widgets/confetti_overlay.dart';
import '../../widgets/entrance.dart';
import '../../widgets/gradient_background.dart';
import '../../widgets/logo.dart';
import '../../widgets/page_transitions.dart';
import '../../widgets/premium_card.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/section_header.dart';

/// The paywall.
class PremiumScreen extends StatefulWidget {
  const PremiumScreen({super.key});

  static Future<void> open(BuildContext context) =>
      Navigator.of(context).push(AppRoutes.zoom<void>(const PremiumScreen()));

  static const List<String> features = <String>[
    'Unlimited AI study plans',
    'Unlimited AI quizzes',
    'AI explanations',
    'Multiple exams at once',
    'Advanced analytics',
    'Custom themes',
    'No advertisements',
  ];

  @override
  State<PremiumScreen> createState() => _PremiumScreenState();
}

class _PremiumScreenState extends State<PremiumScreen> {
  String _selectedId = 'studyflow_pro_yearly';
  bool _celebrate = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<SubscriptionController>().loadOffers();
    });
  }

  Future<void> _purchase() async {
    final SubscriptionController subs = context.read<SubscriptionController>();
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);

    final bool ok = await subs.purchase(_selectedId);
    if (!mounted) return;

    if (ok) {
      Haptics.success();
      setState(() => _celebrate = true);
      await Future<void>.delayed(const Duration(milliseconds: 1900));
      if (mounted) Navigator.of(context).pop();
    } else if (subs.message != null) {
      messenger.showSnackBar(SnackBar(content: Text(subs.message!)));
      subs.clearMessage();
    }
  }

  Future<void> _restore() async {
    final SubscriptionController subs = context.read<SubscriptionController>();
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);

    await subs.restore();
    if (!mounted) return;
    if (subs.message != null) {
      messenger.showSnackBar(SnackBar(content: Text(subs.message!)));
      subs.clearMessage();
    }
  }

  @override
  Widget build(BuildContext context) {
    final SubscriptionController subs = context.watch<SubscriptionController>();
    final AppPalette p = context.palette;

    if (subs.isPro && !_celebrate) return const _AlreadyProView();

    return Scaffold(
      backgroundColor: p.background,
      body: Stack(
        children: <Widget>[
          GradientBackground(
            showParticles: true,
            intensity: 1.5,
            particleCount: 26,
            child: SafeArea(
              child: Column(
                children: <Widget>[
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      AppSpacing.gutter(context),
                      AppSpacing.xs,
                      AppSpacing.gutter(context),
                      0,
                    ),
                    child: Row(
                      children: <Widget>[
                        const Spacer(),
                        CircleIconButton(
                          icon: Icons.close_rounded,
                          tooltip: 'Close',
                          onTap: () => Navigator.of(context).maybePop(),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxWidth: AppSpacing.maxContentWidth,
                        ),
                        child: ListView(
                          padding: EdgeInsets.symmetric(
                            horizontal: AppSpacing.gutter(context),
                          ),
                          children: <Widget>[
                            const Gap(AppSpacing.sm),
                            FadeSlideIn(
                              scaleFrom: 0.85,
                              child: Center(
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: <Widget>[
                                    const StudyFlowLogo(size: 82, progress: 1),
                                    Positioned(
                                      bottom: 0,
                                      right: 0,
                                      child: Container(
                                        padding: const EdgeInsets.all(5),
                                        decoration: BoxDecoration(
                                          gradient: p.accentGradient,
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: p.background,
                                            width: 2.5,
                                          ),
                                        ),
                                        child: const Icon(
                                          Icons.workspace_premium_rounded,
                                          size: 15,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const Gap(AppSpacing.lg),
                            FadeSlideIn(
                              delay: const Duration(milliseconds: 100),
                              child: Text(
                                'Study smarter.\nFinish stronger.',
                                textAlign: TextAlign.center,
                                style: Theme.of(context)
                                    .textTheme
                                    .displaySmall
                                    ?.copyWith(height: 1.15),
                              ),
                            ),
                            const Gap(AppSpacing.xs),
                            FadeSlideIn(
                              delay: const Duration(milliseconds: 160),
                              child: Text(
                                'StudyFlow Pro removes every limit and every ad.',
                                textAlign: TextAlign.center,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyLarge
                                    ?.copyWith(color: p.textSecondary),
                              ),
                            ),
                            const Gap(AppSpacing.xl),

                            // --- Features ---------------------------------
                            ...List<Widget>.generate(
                              PremiumScreen.features.length,
                              (int i) => FadeSlideIn(
                                delay: Duration(milliseconds: 220 + i * 55),
                                offset: 14,
                                child: FeatureRow(
                                  label: PremiumScreen.features[i],
                                  emphasised: i < 3,
                                ),
                              ),
                            ),
                            const Gap(AppSpacing.xl),

                            // --- Pricing ----------------------------------
                            ...List<Widget>.generate(subs.offers.length, (int i) {
                              final PlanOffer offer = subs.offers[i];
                              return Padding(
                                padding:
                                    const EdgeInsets.only(bottom: AppSpacing.sm),
                                child: FadeSlideIn(
                                  delay: Duration(milliseconds: 620 + i * 80),
                                  child: PremiumCard(
                                    offer: offer,
                                    selected: offer.id == _selectedId,
                                    onTap: () =>
                                        setState(() => _selectedId = offer.id),
                                  ),
                                ),
                              );
                            }),
                            const Gap(AppSpacing.md),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // --- CTA ------------------------------------------------
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      AppSpacing.gutter(context),
                      AppSpacing.sm,
                      AppSpacing.gutter(context),
                      AppSpacing.md,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: AppSpacing.maxContentWidth,
                      ),
                      child: Column(
                        children: <Widget>[
                          PrimaryButton(
                            label: 'Start Pro',
                            icon: Icons.workspace_premium_rounded,
                            loading: subs.isBusy,
                            onPressed: _purchase,
                          ),
                          const Gap(AppSpacing.xs),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: <Widget>[
                              TextButton(
                                onPressed: subs.isBusy ? null : _restore,
                                child: Text(
                                  'Restore purchases',
                                  style: TextStyle(
                                    color: p.textSecondary,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              Text(
                                '·',
                                style: TextStyle(color: p.textTertiary),
                              ),
                              TextButton(
                                onPressed: () => _showTerms(context),
                                child: Text(
                                  'Terms',
                                  style: TextStyle(
                                    color: p.textSecondary,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Text(
                            'Cancel anytime in Google Play. Renews automatically.',
                            textAlign: TextAlign.center,
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(
                                  color: p.textTertiary,
                                  fontSize: 11,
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
          if (_celebrate)
            const Positioned.fill(
              child: ConfettiOverlay(play: true, pieces: 90),
            ),
        ],
      ),
    );
  }

  void _showTerms(BuildContext context) {
    final AppPalette p = context.palette;
    showModalBottomSheet<void>(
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
            Text('Subscription terms',
                style: Theme.of(c).textTheme.headlineSmall),
            const Gap(AppSpacing.md),
            Text(
              'Payment is charged to your Google Play account at confirmation. '
              'Subscriptions renew automatically unless cancelled at least 24 '
              'hours before the end of the current period. Manage or cancel in '
              'Google Play > Subscriptions.\n\n'
              // TODO(production): replace with your real hosted policy URLs
              // before submitting to the Play Store — a live privacy policy
              // link is a listing requirement.
              'See our Terms of Service and Privacy Policy for full details.',
              style: Theme.of(c)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: p.textSecondary, height: 1.6),
            ),
            const Gap(AppSpacing.lg),
            PrimaryButton(
              label: 'Close',
              variant: ButtonVariant.secondary,
              onPressed: () => Navigator.of(c).pop(),
            ),
            const Gap(AppSpacing.sm),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------

class _AlreadyProView extends StatelessWidget {
  const _AlreadyProView();

  @override
  Widget build(BuildContext context) {
    final SubscriptionController subs = context.watch<SubscriptionController>();
    final AppPalette p = context.palette;
    final DateTime? expires = subs.status.expiresAt;

    return AppScaffold(
      showParticles: true,
      intensity: 1.3,
      leading: const BackCircleButton(icon: Icons.close_rounded),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            FadeSlideIn(
              scaleFrom: 0.85,
              child: Container(
                width: 92,
                height: 92,
                decoration: BoxDecoration(
                  gradient: p.accentGradient,
                  shape: BoxShape.circle,
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: p.accent.withOpacity(0.5),
                      blurRadius: 38,
                      spreadRadius: -6,
                      offset: const Offset(0, 14),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.workspace_premium_rounded,
                  color: Colors.white,
                  size: 42,
                ),
              ),
            ),
            const Gap(AppSpacing.xl),
            FadeSlideIn(
              delay: const Duration(milliseconds: 110),
              child: Text(
                'You’re on Pro',
                style: Theme.of(context).textTheme.displaySmall,
              ),
            ),
            const Gap(AppSpacing.xs),
            FadeSlideIn(
              delay: const Duration(milliseconds: 170),
              child: Text(
                expires == null
                    ? 'Every feature unlocked. No ads.'
                    : 'Renews on ${expires.day}/${expires.month}/${expires.year}',
                textAlign: TextAlign.center,
                style: Theme.of(context)
                    .textTheme
                    .bodyLarge
                    ?.copyWith(color: p.textSecondary),
              ),
            ),
            const Gap(AppSpacing.xl),
            FadeSlideIn(
              delay: const Duration(milliseconds: 230),
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: PremiumScreen.features
                    .map((String f) => Pill(label: f, color: p.accentSoft))
                    .toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
