import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app.dart';
import 'core/services/service_bundle.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Edge-to-edge with transparent system bars — the gradient backdrop runs
  // behind the status bar, which is most of why the app reads as "premium".
  await SystemChrome.setEnabledSystemUIMode(
    SystemUiMode.edgeToEdge,
    overlays: SystemUiOverlay.values,
  );
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
    ),
  );

  // Portrait-only: every layout here is designed for a single column, and a
  // landscape timer/dashboard would need its own design pass.
  await SystemChrome.setPreferredOrientations(<DeviceOrientation>[
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // TODO(production): initialise Firebase here once google-services.json is in
  // place — it must complete before any service that depends on it:
  //   await Firebase.initializeApp(
  //     options: DefaultFirebaseOptions.currentPlatform,
  //   );

  // Composition root. Everything third-party is chosen inside this call.
  final ServiceBundle services = await ServiceBundle.create();

  runApp(StudyFlowApp(services: services));
}
