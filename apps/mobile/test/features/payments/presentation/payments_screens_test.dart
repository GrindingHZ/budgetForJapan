import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/router/routes.dart';
import 'package:bolui/core/utils/clock.dart';
import 'package:bolui/features/capture/data/services/payment_apps.dart';
import 'package:bolui/features/onboarding/domain/onboarding_rules.dart';
import 'package:bolui/features/payments/presentation/screens/activity_screen.dart';
import 'package:bolui/features/payments/presentation/screens/add_payment_screen.dart';
import 'package:bolui/features/payments/presentation/screens/payment_detail_screen.dart';

import '../../../support/harness.dart';
import '../../../support/seed.dart';
import '../../../support/test_db.dart';

void main() {
  group('Activity', () {
    appTest('this month: newest first with totals; own transfers left out', (
      tester,
      app,
    ) async {
      await seedPayment(app.db, 'a', name: 'Jaya Grocer', amount: '12.50');
      await seedPayment(
        app.db,
        'b',
        name: 'ZUS COFFEE',
        amount: '6.90',
        categoryId: 'food',
        paidAt: 1796011300000,
      );
      await seedPayment(
        app.db,
        'own',
        name: 'TNG EWALLET',
        amount: '50.00',
        ownTransfer: true,
        categoryId: null,
        paidAt: 1796011100000,
      );
      // October: not in this month.
      await seedPayment(app.db, 'oct', name: 'OLD SHOP', paidAt: 1792000000000);
      await app.pump(tester, const ActivityScreen());
      await tester.pumpAndSettle();
      expect(find.text('November 2026'), findsOneWidget);
      expect(find.text('OLD SHOP'), findsNothing);
      expect(find.text('Spent RM 19.40 · Received RM 0.00'), findsOneWidget);
      final zus = tester.getTopLeft(find.text('ZUS COFFEE')).dy;
      final jaya = tester.getTopLeft(find.text('Jaya Grocer')).dy;
      expect(zus, lessThan(jaya));
      expect(find.textContaining('Own transfer'), findsOneWidget);
    });

    appTest('the previous month and All', (tester, app) async {
      await seedPayment(app.db, 'oct', name: 'OLD SHOP', paidAt: 1792000000000);
      await app.pump(tester, const ActivityScreen());
      await tester.pumpAndSettle();
      expect(find.text('OLD SHOP'), findsNothing);
      await tester.tap(find.byKey(const Key('month-prev')));
      await tester.pumpAndSettle();
      expect(find.text('October 2026'), findsOneWidget);
      expect(find.text('OLD SHOP'), findsOneWidget);
      await tester.tap(find.byKey(const Key('month-next')));
      await tester.tap(find.text('All'));
      await tester.pumpAndSettle();
      expect(find.text('OLD SHOP'), findsOneWidget);
    });

    appTest('search and category filter', (tester, app) async {
      await seedPayment(app.db, 'a', name: 'Jaya Grocer');
      await seedPayment(app.db, 'b', name: 'ZUS COFFEE', categoryId: 'food');
      await app.pump(tester, const ActivityScreen());
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('activity-search')), 'zus');
      await tester.pumpAndSettle();
      expect(find.text('Jaya Grocer'), findsNothing);
      expect(find.text('ZUS COFFEE'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('activity-search')), '');
      await tester.tap(find.byKey(const Key('filter-food')));
      await tester.pumpAndSettle();
      expect(find.text('Jaya Grocer'), findsNothing);
      expect(find.text('ZUS COFFEE'), findsOneWidget);
    });

    appTest('Plan → Categorise clears the search text left in the box', (
      tester,
      app,
    ) async {
      await app.prefs.setBool(OnboardingKeys.done, true);
      await app.prefs.setBool(PaymentApps.chosenKey, true);
      await seedPayment(app.db, 'a', name: 'Jaya Grocer', categoryId: null);
      final router = await app.pumpRouter(tester, location: '/activity');
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('activity-search')), 'zus');
      await tester.pumpAndSettle();
      router.go(Routes.activityUncategorized(2026, 11, 1));
      await tester.pumpAndSettle();
      final box = tester.widget<TextField>(
        find.byKey(const Key('activity-search')),
      );
      expect(box.controller!.text, isEmpty);
      expect(find.text('Jaya Grocer'), findsOneWidget);
    });
  });

  group('Payment detail', () {
    appTest(
      'shows all fields; own transfer and hide from leaderboards write the outbox',
      (tester, app) async {
        await seedPayment(app.db, 'p1');
        await app.pump(tester, const PaymentDetailScreen(paymentId: 'p1'));
        await tester.pumpAndSettle();
        expect(find.text('RM 12.50'), findsOneWidget);
        expect(find.text('Jaya Grocer'), findsOneWidget);
        expect(find.text('Groceries'), findsOneWidget);
        expect(find.text('30 Nov, 12:00'), findsOneWidget);
        expect(find.text('From MAE notification'), findsOneWidget);
        expect(find.byKey(const Key('detail-raw')), findsOneWidget);
        expect(find.byKey(const Key('detail-share')), findsOneWidget);
        await tester.tap(find.byKey(const Key('detail-own-transfer')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('detail-hide')));
        await tester.pumpAndSettle();
        final row = await app.db.paymentById('p1').getSingle();
        expect(
          (row.ownTransfer, row.hiddenFromLeaderboards, row.syncState),
          (true, true, 'dirty'),
        );
        expect(await countRows(app.db, 'sync_outbox'), 1);
      },
    );

    appTest('TC-SUG-21 a new category asks Change all; Undo restores', (
      tester,
      app,
    ) async {
      await seedPayment(app.db, 'p1', name: 'ZUS', categoryId: 'other');
      await seedPayment(
        app.db,
        'p2',
        name: 'ZUS',
        categoryId: 'other',
        paidAt: 1796000000000,
      );
      await app.pump(tester, const PaymentDetailScreen(paymentId: 'p1'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('detail-category')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('category-food')).first);
      await tester.pumpAndSettle();
      expect(
        find.text('Also change the past 1 payments to ZUS?'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('change-all')));
      await tester.pumpAndSettle();
      expect((await app.db.paymentById('p2').getSingle()).categoryId, 'food');
      expect(find.text('1 more payment changed'), findsOneWidget);
      await tester.tap(find.widgetWithText(SnackBarAction, 'Undo'));
      await tester.pumpAndSettle();
      expect((await app.db.paymentById('p1').getSingle()).categoryId, 'other');
      expect((await app.db.paymentById('p2').getSingle()).categoryId, 'other');
    });

    appTest('delete asks, then soft-deletes', (tester, app) async {
      await seedPayment(app.db, 'p1');
      await app.pump(tester, const PaymentDetailScreen(paymentId: 'p1'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('payment-delete')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm-delete')));
      await tester.pumpAndSettle();
      expect((await app.db.paymentById('p1').getSingle()).deletedAt, isNotNull);
      expect(find.text('This payment is gone.'), findsOneWidget);
      expect(find.text('Payment deleted'), findsOneWidget);
    });
  });

  group('Add payment', () {
    appTest(
      'TC-CHK-07 a cash payment typed on the number pad is saved with source manual',
      (tester, app) async {
        await app.pump(tester, const AddPaymentScreen());
        await tester.pumpAndSettle();
        final save = find.byKey(const Key('add-save'));
        expect(tester.widget<FilledButton>(save).onPressed, isNull);
        for (final k in ['1', '2', '.', '5']) {
          await tester.tap(find.byKey(Key('pad-$k')));
        }
        await tester.pump();
        expect(find.text('RM 12.5'), findsOneWidget);
        await tester.tap(find.byKey(const Key('add-shop')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('sheet-text')),
          'Pasar Malam',
        );
        await tester.tap(find.byKey(const Key('sheet-save')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('add-category')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('category-food')).first);
        await tester.pumpAndSettle();
        await tester.tap(save);
        await tester.pumpAndSettle();
        final p = await app.db.select(app.db.payments).getSingle();
        expect(
          (
            p.amount.toString(),
            p.counterpartyName,
            p.categoryId,
            p.source,
            p.paidAt,
          ),
          ('12.5', 'Pasar Malam', 'food', 'manual', app.clock.nowMs()),
        );
        expect(p.dedupKey, 'manual:${p.id}');
      },
    );
  });
}
