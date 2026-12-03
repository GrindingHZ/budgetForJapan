import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:bolui/core/database/app_database.dart';
import 'package:bolui/core/database/dedup_checks.dart';
import 'package:bolui/core/platform/capture_host.dart';
import 'package:bolui/core/platform/listener_control.dart';
import 'package:bolui/features/capture/data/services/payment_apps.dart';
import 'package:bolui/features/capture/domain/repositories/pending_payment_repository.dart';
import 'package:bolui/features/capture/presentation/notification_log/notification_log_controller.dart';
import 'package:bolui/features/capture/domain/rules/payment_rules.dart';
import 'package:bolui/features/capture/presentation/notification_log/notification_log_screen.dart';
import 'package:bolui/features/capture/presentation/payment_apps/payment_apps_controller.dart';
import 'package:bolui/features/capture/presentation/payment_apps/payment_apps_screen.dart';
import 'package:bolui/core/platform/device_control.dart';

import '../../../support/harness.dart';
import '../../../support/sync_phone.dart' show paymentRow;
import '../../../support/test_db.dart';

LoggedNotification logRow(
  String id,
  NotificationDisposition d, {
  String body =
      'Successful payment of RM 15.00 to RESTORAN CONTOH. REF: QR123456.',
  String pkg = 'com.maybank2u.life',
  String? key,
  int postTime = 1796011200000,
}) => LoggedNotification(
  id: id,
  packageName: pkg,
  title: 'Maybank',
  body: body,
  postTime: postTime,
  capturedAt: postTime + 500,
  event: CaptureEvent.posted,
  disposition: d,
  detail: null,
  key: key,
);

void main() {
  group('Notification log (BR-CAP-03)', () {
    test('filters (Koban filterLog)', () {
      final rows = [
        logRow('w', NotificationDisposition.waiting),
        logRow('d', NotificationDisposition.skippedDuplicate),
        logRow('e', NotificationDisposition.skippedEmpty),
        logRow('i', NotificationDisposition.infoOnly),
      ];
      expect(filterLog(rows, LogFilter.waiting).map((r) => r.id), ['w']);
      expect(filterLog(rows, LogFilter.notPayment).map((r) => r.id), ['d']);
      expect(filterLog(rows, LogFilter.noText).map((r) => r.id), ['e']);
      expect(filterLog(rows, LogFilter.all).length, 4);
    });

    appTest(
      'rows show what BoLui did; "It\'s a payment" makes a card with no duplicate check',
      (tester, app) async {
        app.listener.log = [
          logRow('w', NotificationDisposition.waiting),
          logRow('d', NotificationDisposition.skippedDuplicate),
        ];
        await app.pump(tester, const NotificationLogScreen());
        await tester.pumpAndSettle();
        expect(find.text('Waiting in Check payments'), findsOneWidget);
        expect(find.text('Duplicate'), findsOneWidget);
        expect(find.byKey(const Key('force-w')), findsNothing);
        await tester.tap(find.byKey(const Key('force-d')));
        await tester.pumpAndSettle();
        expect(await countRows(app.db, 'pending_payments'), 1);
        final card = await app.db.select(app.db.pendingPayments).getSingle();
        expect(card.dedupKey, startsWith('forced:'));
        expect(find.text('Added to Check payments'), findsWidgets);
        await tester.tap(find.byKey(const Key('log-filter-waiting')));
        await tester.pumpAndSettle();
        expect(find.text('Duplicate'), findsNothing);
      },
    );

    appTest('a card saved or dropped since no longer says waiting', (
      tester,
      app,
    ) async {
      final now = app.clock.now().millisecondsSinceEpoch;
      final saved = paymentRow('p1', now: now); // key n-p1, paid now − 1 min
      await app.db.into(app.db.payments).insert(saved.toCompanion(false));
      await app.db
          .into(app.db.droppedNotifications)
          .insert(
            DroppedNotificationRow(
              dedupKey: 'd2',
              notificationKey: dropKey('k2', 1000), // dropped
              droppedAt: now,
            ),
          );
      app.listener.log = [
        logRow(
          's',
          NotificationDisposition.waiting,
          key: 'n-p1',
          postTime: saved.paidAt,
        ),
        logRow('x', NotificationDisposition.waiting, key: 'k2', postTime: 1000),
        logRow('w', NotificationDisposition.waiting, key: 'k3'),
      ];
      await app.pump(tester, const NotificationLogScreen());
      await tester.pumpAndSettle();
      expect(find.text('Saved as a payment'), findsOneWidget);
      expect(find.text('Waiting in Check payments'), findsOneWidget);
      final c = ProviderScope.containerOf(
        tester.element(find.byType(NotificationLogScreen)),
      );
      final state = c.read(notificationLogControllerProvider);
      expect(state.outcomes, {
        's': CardOutcome.saved,
        'x': CardOutcome.notPayment,
      });
      expect(state.copyWith(filter: LogFilter.waiting).shown.map((r) => r.id), [
        'w',
      ]);
    });

    appTest('an empty log says so', (tester, app) async {
      await app.pump(tester, const NotificationLogScreen());
      await tester.pumpAndSettle();
      expect(find.textContaining('No notifications yet'), findsOneWidget);
    });
  });

  group('Payment apps (BR-CAP-01)', () {
    test(
      'first open ticks the installed known apps (Koban initialSelection)',
      () {
        expect(
          initialSelection(
            chosen: false,
            allowlist: const {},
            installed: {
              'com.maybank2u.life',
              'com.example.chat',
              'com.grabtaxi.passenger',
            },
            preselect: PaymentRules.preselectPackages,
          ),
          {'com.maybank2u.life', 'com.grabtaxi.passenger'},
        );
        expect(
          initialSelection(
            chosen: true,
            allowlist: {'x'},
            installed: {'com.maybank2u.life'},
            preselect: PaymentRules.preselectPackages,
          ),
          {'x'},
        );
      },
    );

    test('preselected apps sort first, then by label', () {
      final sorted = sortApps(const [
        InstalledApp(packageName: 'b', label: 'Bee', icon: null),
        InstalledApp(
          packageName: 'com.maybank2u.life',
          label: 'MAE',
          icon: null,
        ),
        InstalledApp(packageName: 'a', label: 'ant', icon: null),
      ], PaymentRules.preselectPackages);
      expect(sorted.map((a) => a.packageName), [
        'com.maybank2u.life',
        'a',
        'b',
      ]);
    });

    appTest('ticks, search and save write settings and the native copy', (
      tester,
      app,
    ) async {
      await app.pump(tester, const PaymentAppsScreen());
      await tester.pumpAndSettle();
      Switch toggle(String pkg) => tester.widget<Switch>(
        find.descendant(
          of: find.byKey(Key('app-$pkg')),
          matching: find.byType(Switch),
        ),
      );
      final mae = toggle('com.maybank2u.life');
      final chat = toggle('com.example.chat');
      expect((mae.value, chat.value), (true, false));
      await tester.tap(find.byKey(const Key('app-com.example.chat')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('apps-search')), 'chat');
      await tester.pumpAndSettle();
      expect(find.text('MAE'), findsNothing);
      await tester.tap(find.byKey(const Key('apps-save')));
      await tester.pumpAndSettle();
      expect(
        (await app.prefs.getStringList(PaymentApps.allowlistKey))!.toSet(),
        {'com.maybank2u.life', 'my.com.tngdigital.ewallet', 'com.example.chat'},
      );
      expect(await app.prefs.getBool(PaymentApps.chosenKey), isTrue);
      expect(app.host.paymentApps, contains('com.example.chat'));
    });
  });
}
