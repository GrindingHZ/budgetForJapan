import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/database/outbox_writer.dart';
import 'package:bolui/core/network/api_client.dart';
import 'package:bolui/core/utils/clock.dart';
import 'package:bolui/core/utils/ids.dart';
import 'package:bolui/features/auth/data/datasources/remote/account_remote.dart';
import 'package:bolui/features/auth/data/models/me_dto.dart';
import 'package:bolui/features/sync/data/datasources/local/sync_local_store.dart';
import 'package:bolui/features/sync/data/datasources/remote/sync_remote.dart';
import 'package:bolui/features/sync/domain/usecases/sync_engine.dart';

import '../support/sync_phone.dart';
import '../support/test_db.dart';

class _Dev implements ApiCredentials {
  _Dev(this.devUser);

  @override
  final String? devUser;

  @override
  Future<String?> bearerToken({bool forceRefresh = false}) async => null;

  @override
  Future<void> onUnauthorized() async {}
}

/// Talks to a real local API (AUTH_MODE=dev) when BOLUI_API_URL is set, e.g.
/// `BOLUI_API_URL=http://localhost:3000 fvm flutter test test/integration`.
/// BOLUI_DEV_USER picks the user (default: a new throwaway username).
void main() {
  final base = Platform.environment['BOLUI_API_URL'];
  final skip = base == null ? 'BOLUI_API_URL not set' : null;
  final given = Platform.environment['BOLUI_DEV_USER'];
  final user =
      given ?? 'it${DateTime.now().millisecondsSinceEpoch % 100000000}';

  test('dev sign-in, consent, push and pull against the real API', () async {
    final dio = buildApiDio(
      baseUrl: base!,
      envName: 'dev',
      clock: const SystemClock(),
      versionCode: () async => '1',
      credentials: () => _Dev(user),
      onUpgradeRequired: () {},
      onClockSkew: (_) {},
    );
    final account = AccountRemote(dio);
    // A throwaway user is deleted again at the end (BR-ACC-08).
    if (given == null) addTearDown(account.deleteMe);
    expect(await account.devUsers(), isA<List<Object>>());
    var me = await account.me();
    if (me.needsConsent) {
      me = await account.update(
        UpdateMeDto(consentVersion: me.currentConsentVersion),
      );
    }
    expect(me.needsConsent, isFalse);

    final db = memoryDb();
    addTearDown(db.close);
    const clock = SystemClock();
    final store = DriftSyncStore(
      db,
      clock: clock,
      ids: const UuidV7Generator(),
    );
    final engine = SyncEngine(api: SyncRemote(dio), store: store, clock: clock);
    final id = const UuidV7Generator().newId();
    await OutboxWriter(
      db,
      clock,
    ).savePayment(paymentRow(id, now: clock.nowMs(), dedupKey: 'it-$id'));
    final r = await engine.run();
    expect(r.outcome, SyncOutcome.ok, reason: '${r.errorCode}');
    expect((await store.status()).pending, 0);

    // A second phone of the same user pulls it.
    final db2 = memoryDb();
    addTearDown(db2.close);
    final store2 = DriftSyncStore(
      db2,
      clock: clock,
      ids: const UuidV7Generator(),
    );
    final r2 = await SyncEngine(
      api: SyncRemote(dio),
      store: store2,
      clock: clock,
    ).run();
    expect(r2.outcome, SyncOutcome.ok);
    final pulled = await (db2.select(
      db2.payments,
    )..where((p) => p.id.equals(id))).getSingleOrNull();
    expect(pulled, isNotNull);
    expect(pulled!.rawNotificationText, contains('SPENT'));
  }, skip: skip);
}
