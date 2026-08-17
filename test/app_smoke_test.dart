import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:studyflow_ai/app.dart';
import 'package:studyflow_ai/core/models/user_profile.dart';
import 'package:studyflow_ai/core/services/local/local_store.dart';
import 'package:studyflow_ai/core/services/service_bundle.dart';

/// Boots the real widget tree.
///
/// The unit tests cover logic; this catches the failures that only appear when
/// Flutter actually lays the app out — unbounded constraints, missing
/// ThemeExtensions, broken provider wiring, overflows.
///
/// NOTE: `pumpAndSettle` is never used. ParticleField and StreakBadge run
/// indefinitely repeating animations, so settling would time out. Every wait
/// here is an explicit `pump(duration)`.
void main() {
  Future<Widget> boot({UserProfile? profile}) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      if (profile != null) LocalStore.kProfile: jsonEncode(profile.toJson()),
    });
    final ServiceBundle services = await ServiceBundle.create();
    return StudyFlowApp(services: services);
  }

  testWidgets('boots to the splash screen without exploding', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(await boot());
    await tester.pump();

    expect(find.byType(StudyFlowApp), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Let the splash's boot timer fire; leaving it pending fails the test
    // binding with "A Timer is still pending after the widget tree was
    // disposed".
    await tester.pump(const Duration(milliseconds: 2000));
    await tester.pump(const Duration(milliseconds: 700));
  });

  testWidgets('a first-run user lands on onboarding', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(await boot());

    // Splash holds for ~1.75s, then cross-fades to the next screen.
    await tester.pump(const Duration(milliseconds: 2000));
    await tester.pump(const Duration(milliseconds: 700));

    expect(find.text('Your exam.'), findsOneWidget);
    expect(find.text('Your pace.'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('onboarding advances through all four pages', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(await boot());
    await tester.pump(const Duration(milliseconds: 2000));
    await tester.pump(const Duration(milliseconds: 700));

    // Page 1 -> 2
    await tester.tap(find.text('Continue'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));
    expect(find.text('What are you\npreparing for?'), findsOneWidget);
    expect(find.text('MDCAT'), findsOneWidget);

    // Selecting an exam type unlocks the CTA.
    await tester.tap(find.text('MDCAT'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    // Page 2 -> 3
    await tester.tap(find.text('Continue'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));
    expect(find.text('How much time\ncan you study?'), findsOneWidget);

    // Page 3 -> 4
    await tester.tap(find.text('Continue'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));
    expect(find.text('Your personalized\nplan is ready.'), findsOneWidget);
    expect(find.text('Build My Plan'), findsOneWidget);

    expect(tester.takeException(), isNull);

    // Page 4's staggered FadeSlideIn delays only start once that page builds,
    // so drain them before the tree is torn down.
    await tester.pump(const Duration(milliseconds: 600));
  });

  testWidgets('a returning user lands on the dashboard empty state', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      await boot(profile: const UserProfile(onboardingComplete: true)),
    );
    await tester.pump(const Duration(milliseconds: 2000));
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump(const Duration(milliseconds: 600));

    // Home with no exam configured.
    expect(find.text('Tell us your exam date'), findsOneWidget);
    expect(find.text('Set up my exam'), findsOneWidget);

    // The bottom navigation is present with all five destinations.
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Plan'), findsOneWidget);
    expect(find.text('AI'), findsOneWidget);
    expect(find.text('Progress'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);

    expect(tester.takeException(), isNull);
  });

  testWidgets('every bottom-navigation tab renders', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      await boot(profile: const UserProfile(onboardingComplete: true)),
    );
    await tester.pump(const Duration(milliseconds: 2000));
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump(const Duration(milliseconds: 600));

    for (final String tab in <String>['Plan', 'AI', 'Progress', 'Profile']) {
      await tester.tap(find.text(tab));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(
        tester.takeException(),
        isNull,
        reason: 'tab "$tab" threw while building',
      );
    }
  });

  testWidgets('renders in light theme without missing tokens', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      await boot(
        profile: const UserProfile(
          onboardingComplete: true,
          themeMode: ThemeMode.light,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 2000));
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Tell us your exam date'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('survives a narrow 320dp screen without overflowing', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320 * 3, 640 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      await boot(profile: const UserProfile(onboardingComplete: true)),
    );
    await tester.pump(const Duration(milliseconds: 2000));
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump(const Duration(milliseconds: 600));

    // A RenderFlex overflow surfaces as an exception here.
    expect(tester.takeException(), isNull);
  });
}
