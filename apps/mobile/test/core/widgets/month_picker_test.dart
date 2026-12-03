import 'package:bolui/features/budget/presentation/screens/plan_screen.dart';
import 'package:bolui/features/payments/presentation/screens/activity_screen.dart';
import 'package:bolui/core/utils/periods.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/harness.dart';
import '../../support/seed.dart';

int _at(int y, int m, int d) => Myt.instant(y, m, d, 12).millisecondsSinceEpoch;

Future<void> _seed(TestApp app) async {
  await seedPayment(app.db, 'aug', paidAt: _at(2026, 8, 5));
  await seedPayment(app.db, 'oct', paidAt: _at(2026, 10, 5));
  await seedPayment(app.db, 'dec25', paidAt: _at(2025, 12, 5));
}

void main() {
  for (final (name, screen, header) in [
    ('Plan', const PlanScreen() as Widget, 'plan-month'),
    ('Activity', const ActivityScreen() as Widget, 'activity-month'),
  ]) {
    appTest('$name: the month opens a grid of months with payments only', (
      tester,
      app,
    ) async {
      await _seed(app);
      await app.pump(tester, screen);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(Key(header)));
      await tester.pumpAndSettle();
      expect(find.text('Pick a month'), findsOneWidget);
      // Payments in Aug and Oct 2026 and Dec 2025, plus the current month.
      for (final k in [
        'month-2026-8',
        'month-2026-10',
        'month-2026-11',
        'month-2025-12',
      ]) {
        expect(find.byKey(Key(k)), findsOneWidget, reason: k);
      }
      expect(find.byKey(const Key('month-2026-9')), findsNothing);
      expect(find.text('2025'), findsOneWidget);
      await tester.tap(find.byKey(const Key('month-2026-8')));
      await tester.pumpAndSettle();
      expect(find.text('August'), findsOneWidget);
    });
  }
}
