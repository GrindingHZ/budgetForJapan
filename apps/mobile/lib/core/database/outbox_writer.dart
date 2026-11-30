import 'dart:convert';

import 'package:drift/drift.dart';

import '../utils/clock.dart';
import '../utils/money.dart';
import 'app_database.dart';
import 'sync_entities.dart';

/// TR-SYN-01: every write of a synced entity goes through here. Each call sets
/// updatedAt = clock.now() and syncState = dirty on the row, writes it, and
/// upserts the outbox row (one row per entity + entityId) in the same
/// transaction. A call inside an outer transaction joins it. The companion is
/// built with nullToAbsent false, so a null (a cleared category, an undone
/// delete) is written too.
///
/// The payload is the push change of spec 12.6:
/// `{entity, op, id, updatedAt, data}`. The sync engine sends it as it is.
class OutboxWriter {
  OutboxWriter(this._db, this._clock);

  final AppDatabase _db;
  final Clock _clock;

  /// Writes (insert or replace) a payment row. A row with deletedAt is a tombstone (op delete).
  Future<PaymentRow> savePayment(PaymentRow row) => _db.transaction(() async {
    final now = _clock.nowMs();
    final stamped = row.copyWith(updatedAt: now, syncState: SyncStates.dirty);
    await _db
        .into(_db.payments)
        .insertOnConflictUpdate(stamped.toCompanion(false));
    await _enqueue(
      SyncEntity.payment,
      stamped.id,
      stamped.deletedAt == null ? OutboxOp.upsert : OutboxOp.delete,
      now,
      paymentData(stamped),
    );
    return stamped;
  });

  Future<CategoryRow> saveCategory(CategoryRow row) => _db.transaction(
    () async {
      final now = _clock.nowMs();
      final stamped = row.copyWith(updatedAt: now, syncState: SyncStates.dirty);
      await _db
          .into(_db.categories)
          .insertOnConflictUpdate(stamped.toCompanion(false));
      await _enqueue(
        SyncEntity.category,
        stamped.id,
        stamped.deletedAt == null ? OutboxOp.upsert : OutboxOp.delete,
        now,
        categoryData(stamped),
      );
      return stamped;
    },
  );

  Future<PlanTargetRow> savePlanTargets(PlanTargetRow row) => _db.transaction(
    () async {
      final now = _clock.nowMs();
      final stamped = row.copyWith(updatedAt: now, syncState: SyncStates.dirty);
      await _db
          .into(_db.planTargets)
          .insertOnConflictUpdate(stamped.toCompanion(false));
      await _enqueue(
        SyncEntity.planTargets,
        stamped.id,
        OutboxOp.upsert,
        now,
        planTargetsData(stamped),
      );
      return stamped;
    },
  );

  Future<MyAccountRow> saveMyAccount(MyAccountRow row) => _db.transaction(
    () async {
      final now = _clock.nowMs();
      final stamped = row.copyWith(updatedAt: now, syncState: SyncStates.dirty);
      await _db
          .into(_db.myAccounts)
          .insertOnConflictUpdate(stamped.toCompanion(false));
      await _enqueue(
        SyncEntity.myAccount,
        stamped.id,
        stamped.deletedAt == null ? OutboxOp.upsert : OutboxOp.delete,
        now,
        myAccountData(stamped),
      );
      return stamped;
    },
  );

  Future<CounterpartyOverrideRow> saveCounterpartyOverride(
    CounterpartyOverrideRow row,
  ) => _db.transaction(() async {
    final now = _clock.nowMs();
    final stamped = row.copyWith(updatedAt: now, syncState: SyncStates.dirty);
    await _db
        .into(_db.counterpartyOverrides)
        .insertOnConflictUpdate(stamped.toCompanion(false));
    await _enqueue(
      SyncEntity.counterpartyOverride,
      stamped.counterpartyKey,
      OutboxOp.upsert,
      now,
      counterpartyOverrideData(stamped),
    );
    return stamped;
  });

  /// One outbox row per (entity, entityId): a new change replaces the old one
  /// (a new seq, so it goes to the end; attempts and lastError start again).
  Future<void> _enqueue(
    SyncEntity entity,
    String id,
    OutboxOp op,
    int nowMs,
    Map<String, Object?> data,
  ) async {
    final payload = jsonEncode({
      'entity': entity.wireName,
      'op': op.wireName,
      'id': id,
      'updatedAt': isoUtc(nowMs),
      'data': data,
    });
    await _db
        .into(_db.syncOutbox)
        .insert(
          SyncOutboxCompanion.insert(
            entity: entity.wireName,
            entityId: id,
            op: op.wireName,
            payloadJson: payload,
            enqueuedAt: nowMs,
          ),
          mode: InsertMode.insertOrReplace,
        );
  }
}

/// ms since 1970 → "2026-11-30T04:12:09.120Z".
String isoUtc(int ms) =>
    DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true).toIso8601String();

/// The wire `data` of a payment (spec 12.6 example). Money is a 2-place string.
Map<String, Object?> paymentData(PaymentRow r) => {
  'amount': Money.plain(r.amount),
  'currency': r.currency,
  'type': r.type,
  'ownTransfer': r.ownTransfer,
  'counterpartyName': r.counterpartyName,
  'counterpartyKey': r.counterpartyKey,
  'counterpartyClass': r.counterpartyClass,
  'categoryId': r.categoryId,
  'note': r.note,
  'paidAt': isoUtc(r.paidAt),
  'source': r.source,
  'sourcePackage': r.sourcePackage,
  'rawNotificationText': r.rawNotificationText,
  'dedupKey': r.dedupKey,
  'captureFormat': r.captureFormat,
  'edited': r.edited,
  'hiddenFromLeaderboards': r.hiddenFromLeaderboards,
};

Map<String, Object?> categoryData(CategoryRow r) => {
  'name': r.name,
  'type': r.type,
  'bucket': r.bucket,
  'countsAsIncome': r.countsAsIncome,
  'canonicalId': r.canonicalId,
  'colorHex': r.colorHex,
  'isDefault': r.isDefault,
  'archived': r.archived,
  'sortOrder': r.sortOrder,
};

Map<String, Object?> planTargetsData(PlanTargetRow r) => {
  'needsPct': r.needsPct,
  'wantsPct': r.wantsPct,
  'savingsPct': r.savingsPct,
};

Map<String, Object?> myAccountData(MyAccountRow r) => {
  'counterpartyKey': r.counterpartyKey,
  'label': r.label,
};

Map<String, Object?> counterpartyOverrideData(CounterpartyOverrideRow r) => {
  'counterpartyKey': r.counterpartyKey,
  'class': r.counterpartyClass,
};
