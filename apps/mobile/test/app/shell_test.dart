import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/widgets/env_banner.dart';
import 'package:bolui/features/capture/data/services/payment_apps.dart';
import 'package:bolui/features/onboarding/domain/onboarding_rules.dart';

import '../support/harness.dart';
import '../support/seed.dart';

void main() {
  Future<void> existingUser(TestApp app) async {
    await app.prefs.setBool(OnboardingKeys.done, true);
    await app.prefs.setBool(PaymentApps.chosenKey, true);
  }

  appTest('the shell has the 5 destinations of ui-direction.md', (
    tester,
    app,
  ) async {
    await existingUser(app);
    await app.pumpRouter(tester);
    await tester.pumpAndSettle();
    // Icons only: each destination is named by its tooltip and semantics.
    for (final label in ['Home', 'Activity', 'Plan', 'Social', 'Me']) {
      expect(
        find.descendant(
          of: find.byKey(const Key('nav-bar')),
          matching: find.byTooltip(label),
        ),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel(label), findsWidgets);
    }
    await tester.tap(find.byKey(const Key('nav-social')));
    await tester.pumpAndSettle();
    expect(find.text('Feed'), findsWidgets);
    expect(find.text('Friends'), findsOneWidget);
    expect(find.text('Groups'), findsOneWidget);
    await tester.tap(find.byKey(const Key('nav-me')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('me-settings')), findsOneWidget);
    await tester.tap(find.byKey(const Key('nav-plan')));
    await tester.pumpAndSettle();
    // The Plan branch is the 50/30/20 screen.
    expect(find.byKey(const Key('plan-month')), findsOneWidget);
  });

  appTest('Back on another tab goes Home first, not out of the app', (
    tester,
    app,
  ) async {
    await existingUser(app);
    final router = await app.pumpRouter(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('nav-activity')));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/activity');
    expect(await tester.binding.handlePopRoute(), isTrue);
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/home');
  });

  appTest(
    'BR-CHK-07 opening the app with waiting cards goes to Check payments',
    (tester, app) async {
      await existingUser(app);
      await seedCard(app.db, 'c1');
      await app.pumpRouter(tester);
      await tester.pumpAndSettle();
      expect(find.text('Check payments'), findsOneWidget);
      expect(find.byKey(const Key('save-payment')), findsOneWidget);
    },
  );

  appTest('BR-CHK-07 the notification shade does not open Check payments; '
      'coming back from the background does', (tester, app) async {
    await existingUser(app);
    final router = await app.pumpRouter(tester);
    await tester.pumpAndSettle();
    router.push('/payments/add');
    // Add payment's amount cursor blinks forever: pump time instead.
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    await seedCard(app.db, 'c1');

    // Pulling the shade down and back: inactive → resumed only.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(find.byKey(const Key('save-payment')), findsNothing);
    expect(find.byKey(const Key('add-save')), findsOneWidget);

    for (final s in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('save-payment')), findsOneWidget);
  });

  appTest('a new user is sent to onboarding', (tester, app) async {
    app.listener.accessGranted = false;
    await app.pumpRouter(tester);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('onb-start')), findsOneWidget);
  });

  appTest('the Share button routes to /share/:paymentId', (tester, app) async {
    await existingUser(app);
    await seedPayment(app.db, 'p1');
    await app.pumpRouter(tester, location: '/payments/p1');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('detail-share')));
    await tester.tap(find.byKey(const Key('detail-share')));
    await tester.pumpAndSettle();
    expect(find.text('Share payment'), findsWidgets);
  });

  testWidgets('TR-NET-11 the non-prod banner shows ENV_NAME and the API host', (
    tester,
  ) async {
    final app = TestApp();
    await app.pump(tester, const EnvBanner(show: true, child: SizedBox()));
    expect(find.byKey(const Key('env-banner')), findsOneWidget);
    expect(find.textContaining('DEV ·'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await app.close();
  });

  testWidgets('prod shows no banner', (tester) async {
    final app = TestApp();
    await app.pump(tester, const EnvBanner(show: false, child: Text('x')));
    expect(find.byKey(const Key('env-banner')), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await app.close();
  });
}
