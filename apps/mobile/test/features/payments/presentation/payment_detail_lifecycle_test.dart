import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/features/budget/presentation/providers/plan_providers.dart';
import 'package:bolui/features/capture/data/services/payment_apps.dart';
import 'package:bolui/features/onboarding/domain/onboarding_rules.dart';
import 'package:bolui/features/payments/presentation/providers/payment_providers.dart';

import '../../../support/harness.dart';
import '../../../support/seed.dart';

void main() {
  appTest('a closed payment or plan month stops watching the database', (
    tester,
    app,
  ) async {
    await app.prefs.setBool(OnboardingKeys.done, true);
    await app.prefs.setBool(PaymentApps.chosenKey, true);
    await seedPayment(app.db, 'p1');
    final router = await app.pumpRouter(tester, location: '/plan');
    await tester.pumpAndSettle();
    final c = ProviderScope.containerOf(
      tester.element(find.byType(Scaffold).first),
    );

    await tester.tap(find.byKey(const Key('plan-month-prev')));
    await tester.pumpAndSettle();
    final previous = c.read(planMonthProvider);
    expect(c.exists(planSummaryProvider(previous)), isTrue);
    await tester.tap(find.byKey(const Key('plan-month-next')));
    await tester.pumpAndSettle();
    expect(c.exists(planSummaryProvider(previous)), isFalse);
    expect(c.exists(planCategorySpendProvider(previous)), isFalse);
    expect(c.exists(planPaymentsProvider(previous.plusMonths(-1))), isFalse);
    // October's payments stay watched: November's categories compare with
    // them.
    expect(c.exists(planPaymentsProvider(previous)), isTrue);

    router.push('/payments/p1');
    await tester.pumpAndSettle();
    expect(c.exists(paymentByIdProvider('p1')), isTrue);
    router.pop();
    await tester.pumpAndSettle();
    expect(c.exists(paymentByIdProvider('p1')), isFalse);
  });
}
