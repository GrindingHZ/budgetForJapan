import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/features/payments/presentation/screens/payment_detail_screen.dart';

import '../../../support/harness.dart';
import '../../../support/seed.dart';

void main() {
  appTest(
    'BR-KEY-02 "This is a shop" on a payment: the override wins and every payment of the key follows',
    (tester, app) async {
      await seedPayment(app.db, 'a', name: 'Ah Seng', categoryId: 'food');
      await seedPayment(
        app.db,
        'b',
        name: 'Ah Seng',
        categoryId: 'food',
        paidAt: 1796000000000,
      );
      await app.pump(tester, const PaymentDetailScreen(paymentId: 'a'));
      await tester.pumpAndSettle();
      expect(find.text('This is a person'), findsOneWidget);
      await tester.tap(find.byKey(const Key('kind-shop')));
      await tester.pumpAndSettle();

      final override = await app.db
          .select(app.db.counterpartyOverrides)
          .getSingle();
      expect(override.counterpartyKey, 'ah seng');
      expect(override.counterpartyClass, 'business');
      final rows = await app.db.select(app.db.payments).get();
      expect(rows.every((r) => r.counterpartyClass == 'business'), isTrue);
      final outbox = await app.db.select(app.db.syncOutbox).get();
      expect(outbox.map((o) => '${o.entity}:${o.entityId}').toSet(), {
        'counterparty_override:ah seng',
        'payment:a',
        'payment:b',
      });

      await tester.tap(find.byKey(const Key('kind-person')));
      await tester.pumpAndSettle();
      final after = await app.db.select(app.db.payments).get();
      expect(after.every((r) => r.counterpartyClass == 'person'), isTrue);
    },
    size: const Size(411, 1600),
  );
}
