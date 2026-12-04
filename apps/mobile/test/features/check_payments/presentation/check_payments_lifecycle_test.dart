import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/features/capture/data/services/payment_apps.dart';
import 'package:bolui/features/check_payments/presentation/screens/check_payments_screen.dart';
import 'package:bolui/features/onboarding/domain/onboarding_rules.dart';

import '../../../support/harness.dart';
import '../../../support/seed.dart';
import '../../../support/test_db.dart';

void main() {
  Future<void> existingUser(TestApp app) async {
    await app.prefs.setBool(OnboardingKeys.done, true);
    await app.prefs.setBool(PaymentApps.chosenKey, true);
  }

  /// The notification shade: Android takes the focus (inactive), then gives it back.
  Future<void> pullShade(WidgetTester tester) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
  }

  Future<void> background(WidgetTester tester) async {
    for (final s in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(s);
      await tester.pump();
    }
    await tester.pumpAndSettle();
  }

  final screens = find.byType(CheckPaymentsScreen, skipOffstage: false);

  appTest('the notification shade does not stack Check payments again', (
    tester,
    app,
  ) async {
    await existingUser(app);
    await seedCard(app.db, 'c1');
    final router = await app.pumpRouter(tester);
    await tester.pumpAndSettle();
    expect(screens, findsOneWidget);

    for (var i = 0; i < 3; i++) {
      await pullShade(tester);
    }
    await background(tester);

    expect(screens, findsOneWidget);
    expect(find.byKey(const ValueKey('dismiss-c1')), findsOneWidget);
    router.pop();
    await tester.pumpAndSettle();
    expect(screens, findsNothing);
    expect(router.state.matchedLocation, '/home');
  });

  appTest('a card captured in the background shows once, on the open screen', (
    tester,
    app,
  ) async {
    await existingUser(app);
    await seedCard(app.db, 'c1', createdAt: 1);
    await app.pumpRouter(tester);
    await tester.pumpAndSettle();

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    await seedCard(
      app.db,
      'c2',
      amount: '8.00',
      merchant: 'KOPI SATU',
      key: 'kopi satu',
      createdAt: 2,
      postTime: 1796007600000,
    );
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(screens, findsOneWidget);
    expect(find.text('2 left'), findsOneWidget);
    expect(find.byKey(const ValueKey('dismiss-c1')), findsOneWidget);
    expect(find.byKey(const ValueKey('behind-c2')), findsOneWidget);
  });

  appTest('after Back, a resume with waiting cards opens one Check payments', (
    tester,
    app,
  ) async {
    await existingUser(app);
    await seedCard(app.db, 'c1');
    final router = await app.pumpRouter(tester);
    await tester.pumpAndSettle();
    router.pop();
    await tester.pumpAndSettle();
    expect(screens, findsNothing);

    await pullShade(tester);
    expect(screens, findsNothing);

    await background(tester);
    await background(tester);

    expect(screens, findsOneWidget);
    router.pop();
    await tester.pumpAndSettle();
    expect(screens, findsNothing);
  });

  appTest('a swiped card does not come back after a resume', (
    tester,
    app,
  ) async {
    await existingUser(app);
    await seedCard(app.db, 'c1', createdAt: 1);
    await seedCard(
      app.db,
      'c2',
      amount: '8.00',
      merchant: 'KOPI SATU',
      key: 'kopi satu',
      createdAt: 2,
      postTime: 1796007600000,
    );
    await app.pumpRouter(tester);
    await tester.pumpAndSettle();
    await tester.drag(
      find.byKey(const ValueKey('dismiss-c1')),
      const Offset(500, 0),
    );
    await tester.pumpAndSettle();

    await pullShade(tester);
    await pullShade(tester);

    expect(screens, findsOneWidget);
    expect(find.byKey(const ValueKey('dismiss-c1')), findsNothing);
    expect(find.byKey(const ValueKey('dismiss-c2')), findsOneWidget);
    expect(find.text('RM 15.00', skipOffstage: false), findsNothing);
    expect(await countRows(app.db, 'payments'), 1);
    expect(await countRows(app.db, 'pending_payments'), 1);
  });

  appTest('a written swipe takes its Undo away when the app leaves the front', (
    tester,
    app,
  ) async {
    await existingUser(app);
    await seedCard(app.db, 'c1');
    await app.pumpRouter(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('save-payment')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('undo-snack')), findsOneWidget);

    await pullShade(tester);

    expect(find.byKey(const Key('undo-snack')), findsNothing);
    expect(await countRows(app.db, 'payments'), 1);
    expect(find.text("You're all caught up"), findsOneWidget);
  });

  appTest('after Back there is no Undo: the swipe was written on leaving', (
    tester,
    app,
  ) async {
    await existingUser(app);
    await seedCard(app.db, 'c1');
    final router = await app.pumpRouter(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('save-payment')));
    await tester.pump();
    router.pop();
    await tester.pumpAndSettle();
    expect(screens, findsNothing);

    // Undo is on the screen that was left; nothing outside it can undo.
    expect(find.widgetWithText(SnackBarAction, 'Undo'), findsNothing);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(await countRows(app.db, 'payments'), 1);
    expect(await countRows(app.db, 'pending_payments'), 0);
  });
}
