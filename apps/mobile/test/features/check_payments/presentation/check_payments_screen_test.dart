import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/features/check_payments/presentation/screens/check_payments_screen.dart';

import '../../../support/harness.dart';
import '../../../support/seed.dart';
import '../../../support/test_db.dart';

void main() {
  late TestApp app;

  Future<void> open(WidgetTester tester) async {
    await app.pump(tester, const CheckPaymentsScreen());
    await tester.pumpAndSettle();
  }

  void check(String description, Future<void> Function(WidgetTester) body) =>
      appTest(description, (tester, a) async {
        app = a;
        await body(tester);
      });

  Future<void> endHold(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
  }

  Future<List<String>> savedShops() async => [
    for (final p in await app.db.select(app.db.payments).get())
      p.counterpartyName,
  ];

  Future<void> threeCards() async {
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
    await seedCard(
      app.db,
      'c3',
      amount: '30.00',
      merchant: 'ALI BIN ABU',
      key: 'ali bin abu',
      cls: 'person',
      createdAt: 3,
      postTime: 1796004000000,
    );
  }

  check('BR-CHK-01 the oldest card is on top with its fields and counter', (
    tester,
  ) async {
    await threeCards();
    await open(tester);
    expect(find.text('3 left'), findsOneWidget);
    expect(find.text('From MAE'), findsWidgets);
    expect(find.text('RM 15.00'), findsWidgets);
    expect(find.text('RESTORAN CONTOH'), findsWidgets);
    expect(find.text('30 Nov, 12:00'), findsWidgets);
    expect(find.text('Uncategorised'), findsWidgets);
    expect(find.byKey(const Key('save-all')), findsNothing);
  });

  check('TC-CHK-01 Save payment saves after the 6 s Undo window', (
    tester,
  ) async {
    await threeCards();
    await open(tester);
    await tester.tap(find.byKey(const Key('save-payment')));
    await tester.pump();
    expect(find.text('Payment saved: RESTORAN CONTOH'), findsOneWidget);
    expect(find.text('2 left'), findsOneWidget);
    expect(await savedShops(), isEmpty);
    await tester.pump(const Duration(seconds: 5));
    expect(await savedShops(), isEmpty);
    await endHold(tester);
    expect(await savedShops(), ['RESTORAN CONTOH']);
    final p = await app.db.select(app.db.payments).getSingle();
    expect(p.syncState, 'dirty');
    expect(await countRows(app.db, 'pending_payments'), 2);
  });

  check('TC-CHK-02 Undo within 6 s brings the card back and saves nothing', (
    tester,
  ) async {
    await threeCards();
    await open(tester);
    await tester.tap(find.byKey(const Key('save-payment')));
    await tester.pumpAndSettle();
    // One Undo, at the top right; the bar only says what happened.
    expect(find.widgetWithText(SnackBarAction, 'Undo'), findsNothing);
    await tester.tap(find.byKey(const Key('undo-top')));
    await tester.pumpAndSettle();
    expect(find.text('3 left'), findsOneWidget);
    await endHold(tester);
    expect(await savedShops(), isEmpty);
    expect(await countRows(app.db, 'pending_payments'), 3);
  });

  check('BR-CHK-02 the Undo bar does not persist, so it never hides Save', (
    tester,
  ) async {
    await threeCards();
    await open(tester);
    await tester.tap(find.byKey(const Key('save-payment')));
    await tester.pumpAndSettle();
    final bar = tester.widget<SnackBar>(find.byKey(const Key('undo-snack')));
    expect(bar.persist, isFalse);
    expect(bar.duration, const Duration(seconds: 6));
    await endHold(tester);
  });

  check('swipe left is Not a payment: a drop marker, no payment', (
    tester,
  ) async {
    await threeCards();
    await open(tester);
    await tester.drag(
      find.byKey(const ValueKey('dismiss-c1')),
      const Offset(-500, 0),
    );
    await tester.pumpAndSettle();
    expect(find.text('Not a payment: RESTORAN CONTOH'), findsOneWidget);
    await endHold(tester);
    expect(await savedShops(), isEmpty);
    expect(await countRows(app.db, 'dropped_notifications'), 1);
  });

  check('swipe right saves; the next swipe writes the first at once', (
    tester,
  ) async {
    await threeCards();
    await open(tester);
    await tester.drag(
      find.byKey(const ValueKey('dismiss-c1')),
      const Offset(500, 0),
    );
    await tester.pumpAndSettle();
    await tester.drag(
      find.byKey(const ValueKey('dismiss-c2')),
      const Offset(500, 0),
    );
    await tester.pumpAndSettle();
    expect(await savedShops(), ['RESTORAN CONTOH']);
    await endHold(tester);
    expect(await savedShops(), ['RESTORAN CONTOH', 'KOPI SATU']);
  });

  check('TC-CHK-03 going to the background writes the held swipe at once', (
    tester,
  ) async {
    await threeCards();
    await open(tester);
    await tester.tap(find.byKey(const Key('save-payment')));
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pumpAndSettle();
    expect(await savedShops(), ['RESTORAN CONTOH']);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await endHold(tester);
  });

  check(
    'TC-CHK-04 a direction-unclear card: Save disabled until a type is picked',
    (tester) async {
      await seedCard(
        app.db,
        'u',
        format: 'unknown',
        unclear: true,
        text: 'Refund for payment RM 9.90 is on the way.',
        amount: '9.90',
      );
      await open(tester);
      expect(find.text('Spent or received? Pick one to save.'), findsOneWidget);
      FilledButton save() => tester.widget<FilledButton>(
        find.descendant(
          of: find.byKey(const Key('save-payment')),
          matching: find.byType(FilledButton),
        ),
      );
      expect(save().onPressed, isNull);
      await tester.tap(find.text('Received'));
      await tester.pumpAndSettle();
      expect(find.text('+ RM 9.90'), findsOneWidget);
      expect(save().onPressed, isNotNull);
      await tester.tap(find.byKey(const Key('save-payment')));
      await endHold(tester);
      final p = await app.db.select(app.db.payments).getSingle();
      expect(p.type, 'received');
    },
  );

  check('TC-CHK-05 Save all shows when every card is sure, with one Undo', (
    tester,
  ) async {
    await seedCard(app.db, 'a', categoryId: 'food', createdAt: 1);
    await seedCard(
      app.db,
      'b',
      amount: '8.00',
      merchant: 'KOPI SATU',
      key: 'kopi satu',
      categoryId: 'food',
      createdAt: 2,
      postTime: 1796007600000,
    );
    await open(tester);
    expect(find.byKey(const Key('save-all')), findsOneWidget);
    await tester.tap(find.byKey(const Key('save-all')));
    await tester.pump();
    expect(find.text('2 payments saved'), findsOneWidget);
    await endHold(tester);
    expect((await savedShops()).length, 2);
  });

  check('TC-CHK-05 Save all is hidden when one card has no picked category', (
    tester,
  ) async {
    await seedCard(app.db, 'a', categoryId: 'food', createdAt: 1);
    await seedCard(
      app.db,
      'b',
      amount: '8.00',
      merchant: 'KOPI SATU',
      key: 'kopi satu',
      createdAt: 2,
      postTime: 1796007600000,
    );
    await open(tester);
    expect(find.byKey(const Key('save-all')), findsNothing);
  });

  check('a category chip picks the category (most used chips, 5.2 row 5)', (
    tester,
  ) async {
    await seedPayment(app.db, 'p1', categoryId: 'food');
    await seedCard(app.db, 'a');
    await open(tester);
    expect(find.byKey(const Key('chip-food')), findsOneWidget);
    await tester.tap(find.byKey(const Key('chip-food')));
    await tester.pumpAndSettle();
    expect(find.text('You picked'), findsOneWidget);
    expect(
      (await app.db.select(app.db.pendingPayments).getSingle()).categoryId,
      'food',
    );
  });

  check('TC-CHK-06 an amount edited to a saved payment shows Already saved', (
    tester,
  ) async {
    await seedPayment(
      app.db,
      'p1',
      amount: '20.00',
      name: 'RESTORAN CONTOH',
      paidAt: 1796011260000,
    );
    await seedCard(app.db, 'a', amount: '25.00');
    await open(tester);
    await tester.tap(find.byKey(const Key('card-amount')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('sheet-amount')), '20.00');
    await tester.tap(find.byKey(const Key('sheet-save')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('save-payment')));
    await endHold(tester);
    expect(
      find.text('Already saved, so it was not added again.'),
      findsOneWidget,
    );
    expect(await countRows(app.db, 'payments'), 1);
  });

  check('an empty list says All caught up', (tester) async {
    await open(tester);
    expect(find.text("You're all caught up"), findsOneWidget);
  });
}
