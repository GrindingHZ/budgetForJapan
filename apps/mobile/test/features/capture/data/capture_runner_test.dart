import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/database/app_database.dart';
import 'package:bolui/core/database/open_database.dart';
import 'package:bolui/core/platform/capture_host.dart';
import 'package:bolui/features/capture/data/services/capture_runner.dart';
import 'package:bolui/features/capture/data/services/payment_apps.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import '../../../support/fake_capture_host.dart';
import '../../../support/test_db.dart';

const maybank = 'com.maybank2u.life';
const qrText =
    'Successful payment of RM 15.00 to RESTORAN CONTOH. REF: QR123456.';
const P = 1762000000000 - 60000;

QueuedNotification row(int id, String pkg, String text) => QueuedNotification(
  id: id,
  logId: 'log-$id',
  packageName: pkg,
  title: null,
  text: text,
  postTime: P,
  notificationKey: 'k$id',
);

/// Ported from Koban capture_main_test (without the legacy import).
void main() {
  late Directory tmp;
  late AppDatabase db;
  late FakeCaptureHost host;
  late SharedPreferencesAsync prefs;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('bolui_capture_main_');
    db = AppDatabase(
      NativeDatabase(
        File('${tmp.path}/bolui.sqlite'),
        setup: configureConnection,
      ),
    );
    host = FakeCaptureHost();
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    prefs = SharedPreferencesAsync();
    await prefs.setStringList(PaymentApps.allowlistKey, [maybank]);
  });

  tearDown(() async {
    await db.close();
    await tmp.delete(recursive: true);
  });

  test('a row queued before Dart started is captured at start', () async {
    host.queue.add(row(1, maybank, qrText));
    await runCapture(host: host, open: () async => db, prefs: prefs);
    expect(host.finished, [(1, 'WAITING', 'RESTORAN CONTOH · RM 15.00')]);
    expect(host.queue, isEmpty);
    expect(await countRows(db, 'pending_payments'), 1);
  });

  test('a drain call after start runs the worker', () async {
    host.queue.add(row(1, maybank, qrText));
    await runCapture(host: host, open: () async => db, prefs: prefs);
    host.queue.add(
      row(
        2,
        maybank,
        'Successful payment of RM 8.00 to KOPI CONTOH. REF: 123456Q.',
      ),
    );
    await host.triggerDrain();
    expect(host.finished, [
      (1, 'WAITING', 'RESTORAN CONTOH · RM 15.00'),
      (2, 'WAITING', 'KOPI CONTOH · RM 8.00'),
    ]);
    expect(host.queue, isEmpty);
    expect(await countRows(db, 'pending_payments'), 2);
  });

  test(
    'a drain call after a failed open opens again and captures the row',
    () async {
      host.queue.add(row(1, maybank, qrText));
      var opens = 0;
      Future<AppDatabase> open() async {
        opens++;
        if (opens == 1) throw StateError('disk not ready');
        return db;
      }

      await expectLater(
        runCapture(host: host, open: open, prefs: prefs),
        throwsStateError,
      );
      expect(host.finished, isEmpty);
      expect(host.queue.length, 1);

      await host.triggerDrain();
      expect(opens, 2);
      expect(host.finished, [(1, 'WAITING', 'RESTORAN CONTOH · RM 15.00')]);
      expect(host.queue, isEmpty);
    },
  );

  test(
    'the capture engine writes nothing to the outbox (waiting payments never sync)',
    () async {
      host.queue.add(row(1, maybank, qrText));
      await runCapture(host: host, open: () async => db, prefs: prefs);
      expect(await countRows(db, 'sync_outbox'), 0);
    },
  );
}
