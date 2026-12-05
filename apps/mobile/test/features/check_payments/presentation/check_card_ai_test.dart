import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/database/app_database.dart';
import 'package:bolui/features/check_payments/presentation/screens/check_payments_screen.dart';

import '../../../support/harness.dart';
import '../../../support/seed.dart';

/// BR-AIX-05: what a card shows of its AI reading.
void main() {
  Future<void> read(
    AppDatabase db,
    String id, {
    bool isPayment = true,
    int? amountSen,
    String? categoryId,
    double confidence = 0.9,
  }) => (db.update(db.pendingPayments)..where((t) => t.id.equals(id))).write(
    PendingPaymentsCompanion(
      aiStatus: const Value('done'),
      aiIsPayment: Value(isPayment),
      aiType: Value(isPayment ? 'spent' : null),
      aiAmountSen: Value(amountSen),
      aiCounterpartyKind: const Value('business'),
      aiCategoryId: Value(categoryId),
      aiConfidence: Value(confidence),
    ),
  );

  Future<void> open(WidgetTester tester, TestApp app) async {
    await app.pump(tester, const CheckPaymentsScreen());
    await tester.pumpAndSettle();
  }

  appTest(
    'a different AI amount shows "AI read RM X"; the card keeps its own',
    (tester, app) async {
      await seedCard(app.db, 'c1');
      await read(app.db, 'c1', amountSen: 1500 * 10);
      await open(tester, app);
      expect(find.text('AI read RM 150.00'), findsOneWidget);
      expect(find.text('RM 15.00'), findsWidgets);
    },
  );

  appTest('the same amount shows no hint', (tester, app) async {
    await seedCard(app.db, 'c1');
    await read(app.db, 'c1', amountSen: 1500);
    await open(tester, app);
    expect(find.byKey(const Key('ai-amount-hint')), findsNothing);
    expect(find.byKey(const Key('ai-not-payment-hint')), findsNothing);
  });

  appTest('"Might not be a payment" at 0.8 and up; the card stays', (
    tester,
    app,
  ) async {
    await seedCard(app.db, 'c1');
    await read(app.db, 'c1', isPayment: false, confidence: 0.85);
    await open(tester, app);
    expect(find.text('Might not be a payment'), findsOneWidget);
    expect(find.text('RESTORAN CONTOH'), findsWidgets);
  });

  appTest('the AI category is picked as "Suggested by AI"', (
    tester,
    app,
  ) async {
    await seedCard(app.db, 'c1');
    await read(app.db, 'c1', amountSen: 1500, categoryId: 'food');
    await open(tester, app);
    expect(find.text('Suggested by AI'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('picked-category')),
        matching: find.text('Food'),
      ),
      findsOneWidget,
    );
  });

  appTest('ADR 0025 a card no rule knew shows "Unchecked" until read', (
    tester,
    app,
  ) async {
    await seedCard(app.db, 'c1', format: 'unknown');
    await open(tester, app);
    expect(find.text('Unchecked'), findsOneWidget);
    await read(app.db, 'c1', amountSen: 1500);
    await tester.pumpAndSettle();
    expect(find.text('Unchecked'), findsNothing);
  });

  appTest('a known card shows no "Unchecked"', (tester, app) async {
    await seedCard(app.db, 'c1');
    await open(tester, app);
    expect(find.text('Unchecked'), findsNothing);
  });
}
