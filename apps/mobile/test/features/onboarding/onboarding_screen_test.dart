import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/features/onboarding/domain/onboarding_rules.dart';
import 'package:bolui/features/onboarding/presentation/onboarding_controller.dart';
import 'package:bolui/features/onboarding/presentation/onboarding_screen.dart';

import '../../support/harness.dart';

void main() {
  appTest(
    'BR-BG-03 onboarding walks through access, apps, battery and Force stop',
    (tester, app) async {
      app.listener.accessGranted = false;
      app.listener.xiaomi = true;
      await app.pump(tester, const OnboardingScreen());
      await tester.pumpAndSettle();
      expect(find.text('Every ringgit, one swipe.'), findsOneWidget);
      await tester.tap(find.byKey(const Key('onb-start')));
      await tester.pumpAndSettle();
      expect(find.text('Step 1 of 3'), findsOneWidget);
      await tester.tap(find.byKey(const Key('onb-access')));
      await tester.pumpAndSettle();
      expect(app.listener.calls, contains('openAccessSettings'));

      // Back from settings without access on Android 14: the blocked help.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.text('Android blocked access'), findsOneWidget);

      // Granted: on to Payment apps.
      app.listener.accessGranted = true;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.text('Step 2 of 3'), findsOneWidget);
      expect(app.listener.calls, contains('ensureActive'));
    },
  );

  appTest(
    'the running step shows the battery, Xiaomi and Force-stop steps (BR-BG-02)',
    (tester, app) async {
      app.listener.xiaomi = true;
      await app.pumpRouter(tester, location: '/onboarding');
      await tester.pumpAndSettle();
      final element = tester.element(find.byType(OnboardingScreen));
      // Jump to the running step through the controller.
      ProviderScope.containerOf(
        element,
      ).read(onboardingControllerProvider.notifier).appsDone();
      await tester.pumpAndSettle();
      expect(find.text('Step 3 of 3'), findsOneWidget);
      expect(find.text('Battery: No restrictions'), findsOneWidget);
      expect(find.byKey(const Key('onb-xiaomi')), findsOneWidget);
      expect(find.byKey(const Key('onb-force-stop')), findsOneWidget);
      expect(find.textContaining('Force stop'), findsWidgets);
      await tester.ensureVisible(find.byKey(const Key('onb-running-next')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('onb-running-next')));
      await tester.pumpAndSettle();
      expect(find.text("You're set"), findsOneWidget);
      await tester.tap(find.byKey(const Key('onb-finish')));
      await tester.pumpAndSettle();
      expect(await app.prefs.getBool(OnboardingKeys.done), isTrue);
      // Onboarding is gone; with access and no saved app choice, Payment apps opens.
      expect(find.byType(OnboardingScreen), findsNothing);
      expect(find.text('Payment apps'), findsWidgets);
    },
    size: const Size(411, 2000),
  );
}
