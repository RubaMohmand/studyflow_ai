import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/services/service_bundle.dart';
import 'core/state/app_controller.dart';
import 'core/state/subscription_controller.dart';
import 'core/theme/app_theme.dart';
import 'features/splash/splash_screen.dart';

/// Root widget. Owns the provider graph and rebuilds the MaterialApp when the
/// user changes theme mode.
class StudyFlowApp extends StatelessWidget {
  const StudyFlowApp({super.key, required this.services});

  final ServiceBundle services;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: <ChangeNotifierProvider<ChangeNotifier>>[
        ChangeNotifierProvider<AppController>(
          create: (_) => AppController(services: services),
        ),
        ChangeNotifierProvider<SubscriptionController>(
          create: (_) => SubscriptionController(
            service: services.subscriptions,
            ads: services.ads,
          ),
        ),
      ],
      child: Consumer<AppController>(
        builder: (BuildContext context, AppController app, Widget? _) {
          return MaterialApp(
            title: 'StudyFlow AI',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: app.themeMode,
            home: const SplashScreen(),
            builder: (BuildContext context, Widget? child) {
              // Clamp accessibility text scaling: the layouts adapt well up to
              // ~1.3x, beyond which the dense cards start to break. Users who
              // need more get the OS-level display zoom instead.
              final MediaQueryData mq = MediaQuery.of(context);
              return MediaQuery(
                data: mq.copyWith(
                  textScaler: mq.textScaler.clamp(
                    minScaleFactor: 0.85,
                    maxScaleFactor: 1.3,
                  ),
                ),
                child: child ?? const SizedBox.shrink(),
              );
            },
          );
        },
      ),
    );
  }
}
