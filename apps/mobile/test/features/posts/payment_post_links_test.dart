import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/features/payments/presentation/screens/payment_detail_screen.dart';

import '../../support/fake_social.dart';
import '../../support/harness.dart';
import '../../support/seed.dart';

void main() {
  late SocialFakes s;
  setUp(() => s = SocialFakes());

  appTest('BR-PST-05 deleting a shared payment asks "Also delete the post?"', (
    tester,
    app,
  ) async {
    await seedPayment(app.db, 'p1');
    await s.links.add('p1', 'post-1');
    await app.pump(
      tester,
      const PaymentDetailScreen(paymentId: 'p1'),
      extra: s.overrides,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('payment-delete')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-delete')));
    await tester.pumpAndSettle();
    expect(find.text('Also delete the post?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('delete-post-too')));
    await tester.pumpAndSettle();
    expect((await app.db.paymentById('p1').getSingle()).deletedAt, isNotNull);
    expect(s.posts.deleted, ['post-1']);
    expect(await s.links.postIdsOf('p1'), isEmpty);
  });

  appTest('Keep post deletes only the payment', (tester, app) async {
    await seedPayment(app.db, 'p1');
    await s.links.add('p1', 'post-1');
    await app.pump(
      tester,
      const PaymentDetailScreen(paymentId: 'p1'),
      extra: s.overrides,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('payment-delete')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-delete')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('keep-post')));
    await tester.pumpAndSettle();
    expect((await app.db.paymentById('p1').getSingle()).deletedAt, isNotNull);
    expect(s.posts.deleted, isEmpty);
  });

  appTest('a payment without posts does not ask', (tester, app) async {
    await seedPayment(app.db, 'p1');
    await app.pump(
      tester,
      const PaymentDetailScreen(paymentId: 'p1'),
      extra: s.overrides,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('payment-delete')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-delete')));
    await tester.pumpAndSettle();
    expect(find.text('Also delete the post?'), findsNothing);
    expect((await app.db.paymentById('p1').getSingle()).deletedAt, isNotNull);
  });

  appTest('BR-PST-01 an own transfer has Share turned off', (
    tester,
    app,
  ) async {
    await seedPayment(app.db, 'p1', ownTransfer: true);
    await app.pump(
      tester,
      const PaymentDetailScreen(paymentId: 'p1'),
      extra: s.overrides,
    );
    await tester.pumpAndSettle();
    final share = find.byKey(const Key('detail-share'));
    await tester.ensureVisible(share);
    expect(
      tester
          .widget<ButtonStyleButton>(
            find.descendant(of: share, matching: find.byType(FilledButton)),
          )
          .onPressed,
      isNull,
    );
    expect(find.byKey(const Key('detail-share-own-transfer')), findsOneWidget);
  });
}
