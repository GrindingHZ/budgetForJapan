import 'package:drift/drift.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/dedup_checks.dart';
import '../../domain/entities/ai_reading.dart';
import '../../domain/entities/waiting_payment.dart';
import '../../domain/repositories/ai_reading_repositories.dart';
import '../../domain/rules/ai_reading_rules.dart';
import '../mappers/waiting_payment_mapper.dart';

/// The AI reading columns of pending_payments. Both the app and the
/// workmanager isolate use it; claims are one transaction each (TR-CAP-01).
class DriftAiReadingStore implements AiReadingStore {
  DriftAiReadingStore(this._db);

  final AppDatabase _db;

  static final _due = [
    AiReadStatus.pending.wireName,
    AiReadStatus.failed.wireName,
  ];

  Expression<bool> _isDue(PendingPayments t, int nowMs) =>
      t.aiStatus.isIn(_due) &
      t.aiAttempts.isSmallerThanValue(AiReadingRules.maxAttempts) &
      t.aiNextAttemptAt.isSmallerOrEqualValue(nowMs);

  @override
  Future<bool> hasDue({required int nowMs}) async =>
      await (_db.select(_db.pendingPayments)
            ..where((t) => _isDue(t, nowMs))
            ..limit(1))
          .getSingleOrNull() !=
      null;

  @override
  Future<List<WaitingPayment>> claimDue({
    required int nowMs,
    required int limit,
    required int leaseMs,
  }) => _db.transaction(() async {
    final rows =
        await (_db.select(_db.pendingPayments)
              ..where((t) => _isDue(t, nowMs))
              ..orderBy([(t) => OrderingTerm.asc(t.createdAt)])
              ..limit(limit))
            .get();
    if (rows.isEmpty) return const <WaitingPayment>[];
    await (_db.update(
      _db.pendingPayments,
    )..where((t) => t.id.isIn([for (final r in rows) r.id]))).write(
      PendingPaymentsCompanion(aiNextAttemptAt: Value(nowMs + leaseMs)),
    );
    return [for (final r in rows) waitingFromRow(r)];
  });

  @override
  Future<void> saveReading(
    String id,
    AiReading reading,
    WaitingPayment Function(WaitingPayment current) merge, {
    bool Function(WaitingPayment current)? drop,
    int nowMs = 0,
  }) => _db.transaction(() async {
    final row = await (_db.select(
      _db.pendingPayments,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    // Saved or dropped while the request ran.
    if (row == null) return;
    final current = waitingFromRow(row);
    if (drop != null && drop(current)) {
      await _db
          .into(_db.droppedNotifications)
          .insert(
            DroppedNotificationRow(
              dedupKey: current.dedupKey,
              notificationKey: dropKey(
                current.notificationKey,
                current.postTime,
              ),
              droppedAt: nowMs,
            ),
            mode: InsertMode.insertOrReplace,
          );
      await (_db.delete(
        _db.pendingPayments,
      )..where((t) => t.id.equals(id))).go();
      return;
    }
    var columns = aiReadingColumns(
      reading,
    ).copyWith(aiStatus: Value(AiReadStatus.done.wireName));
    if (!current.edited) {
      final merged = editableFromWaiting(merge(current));
      columns = columns.copyWith(
        amount: merged.amount,
        merchant: merged.merchant,
        transactionType: merged.transactionType,
        categoryId: merged.categoryId,
        directionUnclear: merged.directionUnclear,
        counterpartyKey: merged.counterpartyKey,
        counterpartyClass: merged.counterpartyClass,
        ownTransfer: merged.ownTransfer,
      );
    }
    await (_db.update(
      _db.pendingPayments,
    )..where((t) => t.id.equals(id))).write(columns);
  });

  @override
  Future<void> markFailed(String id, {required int nowMs}) =>
      _db.transaction(() async {
        final row = await (_db.select(
          _db.pendingPayments,
        )..where((t) => t.id.equals(id))).getSingleOrNull();
        if (row == null) return;
        final attempts = row.aiAttempts + 1;
        await (_db.update(
          _db.pendingPayments,
        )..where((t) => t.id.equals(id))).write(
          PendingPaymentsCompanion(
            aiStatus: Value(AiReadStatus.failed.wireName),
            aiAttempts: Value(attempts),
            aiNextAttemptAt: Value(
              nowMs + AiReadingRules.retryDelay(attempts).inMilliseconds,
            ),
          ),
        );
      });
}
