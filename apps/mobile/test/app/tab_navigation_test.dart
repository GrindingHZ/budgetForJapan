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
}
