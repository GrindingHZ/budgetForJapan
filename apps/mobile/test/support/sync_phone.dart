import 'package:decimal/decimal.dart';
import 'package:bolui/core/database/app_database.dart';
import 'package:bolui/core/database/outbox_writer.dart';
import 'package:bolui/core/utils/clock.dart';
import 'package:bolui/core/utils/ids.dart';
import 'package:bolui/features/sync/data/datasources/local/sync_local_store.dart';
import 'package:bolui/features/sync/domain/usecases/sync_engine.dart';

import 'fake_sync_server.dart';
import 'harness.dart' show testNow;
import 'test_db.dart';

/// A phone for sync tests: its own database, clock, outbox and engine,
/// talking to a shared [FakeSyncServer].
class SyncPhone {
  SyncPhone(FakeSyncServer server, {required String name, DateTime? now})
    : db = memoryDb(),
      clock = FixedClock(now ?? testNow),
      ids = SequentialIdGenerator('$name-') {
    api = FakeSyncApi(server);
    store = DriftSyncStore(db, clock: clock, ids: ids);
    engine = SyncEngine(api: api, store: store, clock: clock);
    writer = OutboxWriter(db, clock);
    local = DriftLocalAccountData(db, clock: clock, ids: ids);
  }

  final AppDatabase db;
  final FixedClock clock;
  final SequentialIdGenerator ids;
  late final FakeSyncApi api;
  late final DriftSyncStore store;
  late final SyncEngine engine;
  late final OutboxWriter writer;
  late final DriftLocalAccountData local;

  Future<SyncReport> sync() => engine.run();

  Future<PaymentRow> savePayment(
    String id, {
    String amount = '12.50',
    String? categoryId = 'groceries',
    String? dedupKey,
    String name = 'Jaya Grocer',
    String? note,
    int? deletedAt,
  }) => writer.savePayment(
    paymentRow(
      id,
      amount: amount,
      categoryId: categoryId,
      dedupKey: dedupKey,
      name: name,
      note: note,
      deletedAt: deletedAt,
      now: clock.nowMs(),
    ),
  );

  Future<PaymentRow?> payment(String id) =>
      (db.select(db.payments)..where((p) => p.id.equals(id))).getSingleOrNull();

  Future<List<PaymentRow>> payments() => db.select(db.payments).get();

  Future<int> outboxCount() async =>
      (await db.select(db.syncOutbox).get()).length;

  Future<void> close() => db.close();
}

PaymentRow paymentRow(
  String id, {
  String amount = '12.50',
  String? categoryId = 'groceries',
  String? dedupKey,
  String name = 'Jaya Grocer',
  String? note,
  int? deletedAt,
  required int now,
}) => PaymentRow(
  id: id,
  amount: Decimal.parse(amount),
  currency: 'MYR',
  type: 'spent',
  ownTransfer: false,
  counterpartyName: name,
  counterpartyKey: name.toLowerCase(),
  counterpartyClass: 'business',
  categoryId: categoryId,
  note: note,
  paidAt: now - 60000,
  source: 'notification',
  sourcePackage: 'com.maybank2u.life',
  rawNotificationText: 'You have SPENT RM $amount AT $name',
  notificationKey: 'n-$id',
  dedupKey: dedupKey ?? 'dedup-$id',
  captureFormat: 'known',
  edited: false,
  hiddenFromLeaderboards: false,
  createdAt: now,
  updatedAt: now,
  deletedAt: deletedAt,
  syncState: 'dirty',
);
