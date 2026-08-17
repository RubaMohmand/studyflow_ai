import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/state/app_controller.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_spacing.dart';
import '../../widgets/gradient_background.dart';
import '../../widgets/logo.dart';
import '../../widgets/page_transitions.dart';
import '../onboarding/onboarding_screen.dart';
import '../shell/root_shell.dart';

/// Splash: logo scale-in, ring draw, gradient glow bloom, floating particles.
///
/// It also covers the real bootstrap work (reading local storage), so the
/// animation is doing something useful rather than padding the launch.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1650),
  );

  late final Animation<double> _logoScale = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.0, 0.55, curve: AppCurves.emphasized),
  );

  late final Animation<double> _ring = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.15, 0.85, curve: Curves.easeOutCubic),
  );

  late final Animation<double> _text = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.45, 1.0, curve: AppCurves.emphasized),
  );

  @override
  void initState() {
    super.initState();
    _intro.forward();

    // bootstrap() runs synchronously up to its first await and calls
    // notifyListeners(), which would fire during this build phase and trip
    // "setState() called during build". Defer it by one frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _boot();
    });
  }

  Future<void> _boot() async {
    final AppController controller = context.read<AppController>();

    // Run the real load and the minimum splash time concurrently, then go as
    // soon as both are done — never an artificial wait on a fast device.
    await Future.wait<void>(<Future<void>>[
      controller.bootstrap(),
      Future<void>.delayed(const Duration(milliseconds: 1750)),
    ]);

    if (!mounted) return;

    Navigator.of(context).pushReplacement(
      AppRoutes.fade(
        controller.hasOnboarded
            ? const RootShell()
            : const OnboardingScreen(),
      ),
    );
  }

  @override
  void dispose() {
    _intro.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;

    return Scaffold(
      backgroundColor: p.background,
      body: GradientBackground(
        showParticles: true,
        intensity: 1.35,
        particleCount: 26,
        child: Center(
          child: AnimatedBuilder(
            animation: _intro,
            builder: (BuildContext context, Widget? _) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Transform.scale(
                    scale: 0.72 + 0.28 * _logoScale.value,
                    child: Opacity(
                      opacity: _logoScale.value.clamp(0.0, 1.0),
                      child: StudyFlowLogo(
                        size: 108,
                        progress: _ring.value,
                      ),
                    ),
                  ),
                  const Gap(AppSpacing.xl),
                  Opacity(
                    opacity: _text.value.clamp(0.0, 1.0),
                    child: Transform.translate(
                      offset: Offset(0, 14 * (1 - _text.value)),
                      child: Column(
                        children: <Widget>[
                          const StudyFlowWordmark(fontSize: 30),
                          const Gap(AppSpacing.xs),
                          Text(
                            'Tell us your exam date.',
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(color: p.textSecondary),
                          ),
                          Text(
                            "We'll build your study plan.",
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(color: p.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
