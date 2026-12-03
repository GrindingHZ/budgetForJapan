import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/di/slots.dart';
import 'package:bolui/features/home/presentation/screens/home_screen.dart';

import '../../support/harness.dart';
import '../../support/seed.dart';

void main() {
  appTest('Home shows tracking on and the latest payments; the waiting count '
      'lives in the navigation island', (tester, app) async {
    await seedCard(app.db, 'c1');
    await seedCard(app.db, 'c2', amount: '8.00', postTime: 1796007600000);
    await seedPayment(app.db, 'p1');
    // The 50/30/20 card has its own test; here only the latest payments.
    await app.pump(
      tester,
      const HomeScreen(),
      extra: [homePlanCardSlotProvider.overrideWithValue(null)],
    );
    await tester.pumpAndSettle();
    expect(find.text('Tracking payments'), findsOneWidget);
    expect(find.text('2 payments to check'), findsNothing);
    expect(find.text('Jaya Grocer'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('payment-p1')),
        matching: find.text('RM 12.50'),
      ),
      findsOneWidget,
    );
    expect(find.textContaining('Groceries'), findsOneWidget);
  });

  appTest(
    'TC-BG-06 notification access off: Home shows tracking stopped with Fix',
    (tester, app) async {
      app.listener.accessGranted = false;
      app.listener.connected = false;
      await app.pump(tester, const HomeScreen());
      await tester.pumpAndSettle();
      expect(find.text('Tracking stopped'), findsOneWidget);
      expect(find.text('Fix'), findsOneWidget);
      expect(find.byKey(const Key('waiting-card')), findsNothing);
      expect(
        find.text('No payments yet. They show up here after you check them.'),
        findsOneWidget,
      );
    },
  );

  appTest('a received payment shows + RM in the received colour', (
    tester,
    app,
  ) async {
    await seedPayment(
      app.db,
      'r',
      name: 'ALI',
      type: 'received',
      amount: '20.00',
      categoryId: 'income',
    );
    await app.pump(tester, const HomeScreen());
    await tester.pumpAndSettle();
    expect(find.text('+ RM 20.00'), findsOneWidget);
  });

  appTest('the 50/30/20 slot shows what the budget feature provides', (
    tester,
    app,
  ) async {
    await seedPayment(app.db, 'p1');
    await app.pump(
      tester,
      const HomeScreen(),
      extra: [
        homePlanCardSlotProvider.overrideWithValue(
          (_) => const Text('PLAN CARD'),
        ),
      ],
    );
    await tester.pumpAndSettle();
    expect(find.text('PLAN CARD'), findsOneWidget);
  });
}
