import 'package:bolui/features/capture/data/services/payment_apps.dart';
import 'package:bolui/features/onboarding/domain/onboarding_rules.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/harness.dart';
import '../support/seed.dart';

void main() {
  Future<void> existingUser(TestApp app) async {
    await app.prefs.setBool(OnboardingKeys.done, true);
    await app.prefs.setBool(PaymentApps.chosenKey, true);
  }

  Future<void> manyPayments(TestApp app) async {
    for (var i = 0; i < 40; i++) {
      await seedPayment(
        app.db,
        'p$i',
        name: 'Shop $i',
        paidAt: 1796011200000 - i * 3600000,
      );
    }
  }

  ScrollPosition activityList(WidgetTester tester) => tester
      .state<ScrollableState>(
        find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .hitTestable()
            .last,
      )
      .position;

  appTest('the + is in the same spot on Home and Activity', (
    tester,
    app,
  ) async {
    await existingUser(app);
    await seedPayment(app.db, 'p1');
    await app.pumpRouter(tester);
    await tester.pumpAndSettle();
    final home = tester.getRect(find.byKey(const Key('home-add-payment')));
    await tester.tap(find.byKey(const Key('nav-activity')));
    await tester.pumpAndSettle();
    final activity = tester.getRect(find.byKey(const Key('activity-add')));
    expect(activity, home);
  });

  appTest('tapping the open Activity tab scrolls its list to the top', (
    tester,
    app,
  ) async {
    await existingUser(app);
    await manyPayments(app);
    await app.pumpRouter(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('nav-activity')));
    await tester.pumpAndSettle();
    await tester.drag(
      find.byKey(const Key('activity-totals')),
      const Offset(0, -1500),
    );
    await tester.pumpAndSettle();
    final list = activityList(tester);
    expect(list.pixels, greaterThan(0));

    await tester.tap(find.byKey(const Key('nav-activity')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    // Animated, not a jump.
    expect(list.pixels, greaterThan(0));
    await tester.pumpAndSettle();
    expect(list.pixels, 0);
  });

  appTest('tapping another tab keeps where Activity was', (tester, app) async {
    await existingUser(app);
    await manyPayments(app);
    await app.pumpRouter(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('nav-activity')));
    await tester.pumpAndSettle();
    await tester.drag(
      find.byKey(const Key('activity-totals')),
      const Offset(0, -1500),
    );
    await tester.pumpAndSettle();
    final scrolled = activityList(tester).pixels;
    await tester.tap(find.byKey(const Key('nav-home')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('nav-activity')));
    await tester.pumpAndSettle();
    expect(activityList(tester).pixels, scrolled);
  });

  appTest('tapping the open tab with a screen on it goes back to its root', (
    tester,
    app,
  ) async {
    await existingUser(app);
    await app.pumpRouter(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('nav-activity')));
    await tester.pumpAndSettle();
    final tab = tester.state<NavigatorState>(
      find
          .ancestor(
            of: find.byKey(const Key('activity-search')),
            matching: find.byType(Navigator),
          )
          .first,
    );
    tab.push(
      MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('nested', key: Key('sub'))),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sub')), findsOneWidget);

    await tester.tap(find.byKey(const Key('nav-activity')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sub')), findsNothing);
    expect(tab.canPop(), isFalse);
    expect(find.byKey(const Key('activity-search')), findsOneWidget);
  });
}
