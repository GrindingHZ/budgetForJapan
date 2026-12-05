import 'package:bolui/features/capture/data/services/payment_apps.dart';
import 'package:bolui/features/onboarding/domain/onboarding_rules.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/harness.dart';
import '../../support/seed.dart';

void main() {
  Future<void> existingUser(TestApp app) async {
    await app.prefs.setBool(OnboardingKeys.done, true);
    await app.prefs.setBool(PaymentApps.chosenKey, true);
  }

  bool searchFocused(WidgetTester tester) => tester
      .widget<TextField>(find.byKey(const Key('activity-search')))
      .focusNode!
      .hasFocus;

  appTest('Home search opens Activity ready to type', (tester, app) async {
    await existingUser(app);
    await seedPayment(app.db, 'p1');
    await app.pumpRouter(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Search shop or note'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('activity-search')), findsOneWidget);
    expect(searchFocused(tester), isTrue);
  });

  appTest('Home search focuses Activity search when Activity was open before', (
    tester,
    app,
  ) async {
    await existingUser(app);
    await seedPayment(app.db, 'p1');
    await app.pumpRouter(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('nav-activity')));
    await tester.pumpAndSettle();
    expect(searchFocused(tester), isFalse);
    await tester.tap(find.byKey(const Key('nav-home')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Search shop or note'));
    await tester.pumpAndSettle();
    expect(searchFocused(tester), isTrue);
    expect(tester.testTextInput.isVisible, isTrue);
  });

  appTest('a normal visit to Activity does not focus search', (
    tester,
    app,
  ) async {
    await existingUser(app);
    await app.pumpRouter(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('nav-activity')));
    await tester.pumpAndSettle();
    expect(searchFocused(tester), isFalse);
    expect(tester.testTextInput.isVisible, isFalse);
  });

  appTest('a tap outside the search field drops focus', (tester, app) async {
    await existingUser(app);
    await seedPayment(app.db, 'p1');
    await app.pumpRouter(tester, location: '/activity');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('activity-search')));
    await tester.pump();
    expect(searchFocused(tester), isTrue);
    await tester.tapAt(const Offset(200, 600));
    await tester.pump();
    expect(searchFocused(tester), isFalse);
  });

  appTest('Back while searching closes the search, then leaves Activity', (
    tester,
    app,
  ) async {
    await existingUser(app);
    await seedPayment(app.db, 'p1');
    final router = await app.pumpRouter(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Search shop or note'));
    await tester.pumpAndSettle();
    expect(searchFocused(tester), isTrue);

    expect(await tester.binding.handlePopRoute(), isTrue);
    await tester.pumpAndSettle();
    expect(searchFocused(tester), isFalse);
    expect(router.state.uri.path, '/activity');

    expect(await tester.binding.handlePopRoute(), isTrue);
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/home');
  });

  appTest('scrolling the list puts the keyboard away', (tester, app) async {
    await existingUser(app);
    for (var i = 0; i < 20; i++) {
      await seedPayment(app.db, 'p$i', paidAt: 1796011200000 - i * 3600000);
    }
    await app.pumpRouter(tester, location: '/activity');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('activity-search')));
    await tester.pump();
    expect(searchFocused(tester), isTrue);
    await tester.drag(
      find.byKey(const Key('activity-totals')),
      const Offset(0, -300),
    );
    await tester.pumpAndSettle();
    expect(searchFocused(tester), isFalse);
  });
}
