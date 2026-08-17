import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/services/auth/auth_service.dart';
import '../../core/services/haptics.dart';
import '../../core/state/app_controller.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_spacing.dart';
import '../../widgets/app_scaffold.dart';
import '../../widgets/entrance.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/logo.dart';
import '../../widgets/page_transitions.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/section_header.dart';

/// Account screen.
///
/// The product works fully signed-out — a device-local uid is minted at first
/// launch and everything persists locally. Signing in exists purely to attach
/// an identity so progress can follow the user to another device once
/// Firebase Auth is wired up.
///
/// While [LocalAuthService] is the active implementation, no credentials are
/// verified and nothing leaves the device. The UI says so plainly rather than
/// pretending otherwise.
class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  static Future<void> open(BuildContext context) =>
      Navigator.of(context).push<void>(
        AppRoutes.fadeUp<void>(const AccountScreen()),
      );

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();

  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final AuthUser? user =
        context.read<AppController>().services.auth.currentUser;
    if (user != null && user.email.isNotEmpty) _email.text = user.email;
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  bool get _isValid =>
      _email.text.contains('@') &&
      _email.text.trim().length > 4 &&
      _password.text.length >= 6;

  Future<void> _signIn() async {
    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      await context
          .read<AppController>()
          .services
          .auth
          .signInWithEmail(_email.text.trim(), _password.text);
      if (!mounted) return;
      Haptics.success();
      setState(() => _busy = false);
      Navigator.of(context).maybePop();
    } catch (_) {
      if (!mounted) return;
      Haptics.warning();
      setState(() {
        _busy = false;
        _error = 'Could not sign in. Check your details and try again.';
      });
    }
  }

  Future<void> _signOut() async {
    await context.read<AppController>().services.auth.signOut();
    if (!mounted) return;
    Haptics.medium();
    setState(() {
      _password.clear();
      _email.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final AuthService auth = context.watch<AppController>().services.auth;
    final AuthUser? user = auth.currentUser;
    final bool signedIn = user != null && !user.isAnonymous;

    return AppScaffold(
      title: 'Account',
      leading: const BackCircleButton(),
      showParticles: true,
      child: ListView(
        padding: const EdgeInsets.only(top: AppSpacing.md, bottom: AppSpacing.xl),
        children: <Widget>[
          const FadeSlideIn(
            scaleFrom: 0.88,
            child: Center(
              child: StudyFlowLogo(size: 72, progress: 1),
            ),
          ),
          const Gap(AppSpacing.xl),

          if (signedIn) ...<Widget>[
            FadeSlideIn(
              delay: const Duration(milliseconds: 90),
              child: GlassCard(
                glass: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            gradient: p.accentGradient,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.person_rounded,
                            color: Colors.white,
                            size: 21,
                          ),
                        ),
                        const Gap.h(12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Text(
                                'Signed in',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleLarge
                                    ?.copyWith(color: p.textPrimary),
                              ),
                              const Gap(2),
                              Text(
                                user.email,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(color: p.textSecondary),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const Gap(AppSpacing.md),
                    Pill(
                      label: 'ID ${user.uid}',
                      color: p.textTertiary,
                      dense: true,
                    ),
                  ],
                ),
              ),
            ),
            const Gap(AppSpacing.lg),
            FadeSlideIn(
              delay: const Duration(milliseconds: 160),
              child: PrimaryButton(
                label: 'Sign out',
                icon: Icons.logout_rounded,
                variant: ButtonVariant.secondary,
                onPressed: _signOut,
              ),
            ),
          ] else ...<Widget>[
            FadeSlideIn(
              delay: const Duration(milliseconds: 80),
              child: Text(
                'Save your progress',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.displaySmall,
              ),
            ),
            const Gap(AppSpacing.xs),
            FadeSlideIn(
              delay: const Duration(milliseconds: 130),
              child: Text(
                'Optional. StudyFlow works fully signed-out — an account just '
                'lets your plan and streak follow you to another device.',
                textAlign: TextAlign.center,
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: p.textSecondary, height: 1.55),
              ),
            ),
            const Gap(AppSpacing.xl),
            FadeSlideIn(
              delay: const Duration(milliseconds: 190),
              child: TextField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autocorrect: false,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  hintText: 'Email',
                  prefixIcon: Icon(Icons.alternate_email_rounded, size: 19),
                ),
              ),
            ),
            const Gap(AppSpacing.sm),
            FadeSlideIn(
              delay: const Duration(milliseconds: 230),
              child: TextField(
                controller: _password,
                obscureText: true,
                textInputAction: TextInputAction.done,
                onChanged: (_) => setState(() {}),
                onSubmitted: (_) => _isValid ? _signIn() : null,
                decoration: const InputDecoration(
                  hintText: 'Password',
                  prefixIcon: Icon(Icons.lock_outline_rounded, size: 19),
                ),
              ),
            ),
            if (_error != null) ...<Widget>[
              const Gap(AppSpacing.xs),
              Text(
                _error!,
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: p.danger),
              ),
            ],
            const Gap(AppSpacing.lg),
            FadeSlideIn(
              delay: const Duration(milliseconds: 280),
              child: PrimaryButton(
                label: 'Continue',
                loading: _busy,
                onPressed: _isValid && !_busy ? _signIn : null,
              ),
            ),
            const Gap(AppSpacing.xs),
            FadeSlideIn(
              delay: const Duration(milliseconds: 320),
              child: PrimaryButton(
                label: 'Keep using this device only',
                variant: ButtonVariant.ghost,
                size: ButtonSize.medium,
                onPressed: () => Navigator.of(context).maybePop(),
              ),
            ),
          ],

          const Gap(AppSpacing.xl),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(Icons.info_outline_rounded, size: 14, color: p.textTertiary),
              const Gap.h(8),
              Expanded(
                child: Text(
                  auth is LocalAuthService
                      // Say exactly what this build does — implying real
                      // authentication here would be misleading.
                      ? 'This build uses a device-local identity. No password '
                          'is checked and nothing is uploaded. Wire up Firebase '
                          'Auth (see the TODO in auth_service.dart) to enable '
                          'real accounts and cross-device sync.'
                      : 'Your account is managed by Firebase Authentication.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: p.textTertiary,
                        fontSize: 11.5,
                        height: 1.5,
                      ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
