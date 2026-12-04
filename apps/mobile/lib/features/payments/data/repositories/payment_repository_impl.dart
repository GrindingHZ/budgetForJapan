import 'package:drift/drift.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/dedup_checks.dart';
import '../../../../core/database/outbox_writer.dart';
import '../../../../core/database/sync_entities.dart';
import '../../../../core/utils/clock.dart';
import '../../../../core/utils/ids.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/utils/undoable.dart';
import '../../../capture/domain/entities/waiting_payment.dart';
import '../../../capture/domain/repositories/my_accounts_repository.dart';
import '../../../capture/domain/rules/counterparty_class.dart';
import '../../../capture/domain/rules/counterparty_classifier.dart';
import '../../../capture/domain/rules/counterparty_key.dart';
import '../../../capture/domain/rules/merchant_normalizer.dart';
import '../../../capture/domain/rules/types.dart';
import '../../domain/entities/payment.dart';
import '../../domain/entities/payment_type.dart';
import '../../domain/repositories/payment_repository.dart';
import '../mappers/payment_mapper.dart';

String? _blankToNull(String? text) {
  final trimmed = text?.trim();
  return trimmed == null || trimmed.isEmpty ? null : trimmed;
}

/// The saved payments on drift. A port of Koban `ExpenseRepository`
/// (saveConfirmed, applyToPast). Every write goes through [OutboxWriter].
class PaymentRepositoryImpl implements PaymentRepository {
  PaymentRepositoryImpl(
    this._db,
    this._outbox, {
    required Clock clock,
    required IdGenerator ids,
    CounterpartyOverrideRepository? overrides,
  }) : _clock = clock,
       _ids = ids,
       _overrides = overrides;

  final AppDatabase _db;
  final OutboxWriter _outbox;
  final Clock _clock;
  final IdGenerator _ids;
  final CounterpartyOverrideRepository? _overrides;

  List<Payment> _map(List<PaymentRow> rows) => [
    for (final r in rows) paymentFromRow(r),
  ];

  @override
  Stream<List<Payment>> watchAll() => _db.activePayments().watch().map(_map);

  @override
  Stream<List<Payment>> watchInRange(int startMs, int endMs) =>
      _db.activePaymentsInRange(startMs, endMs).watch().map(_map);

  @override
  Stream<List<Payment>> watchLatest(int count) =>
      _db.latestPayments(count).watch().map(_map);

  @override
  Stream<Payment?> watchById(String id) => _db
      .paymentById(id)
      .watchSingleOrNull()
      .map((r) => r == null || r.deletedAt != null ? null : paymentFromRow(r));

  @override
  Future<Payment?> byId(String id) async {
    final r = await _db.paymentById(id).getSingleOrNull();
    return r == null ? null : paymentFromRow(r);
  }

  @override
  Future<bool> saveConfirmed(
    WaitingPayment p, {
    String? categoryId,
  }) => _db.transaction(() async {
    final amount = Money.round(p.amount);
    // BR-CHK-03: an edited card is still checked for duplicates when saved.
    if (!p.dedupKey.startsWith(forcedDedupPrefix) &&
        await _db.hasPaymentFor(
          amount: amount,
          type: p.type.wireName,
          merchant: p.merchant,
          postTime: p.postTime,
          dedupKey: p.dedupKey,
          notificationKey: p.notificationKey,
        )) {
      return false;
    }
    // The unique dedup key: a deleted payment with the same key covers it too.
    if (await _db.findPaymentByDedupKey(p.dedupKey).getSingleOrNull() != null) {
      return false;
    }
    final now = _clock.nowMs();
    await _outbox.savePayment(
      PaymentRow(
        id: _ids.newId(),
        amount: amount,
        currency: p.currency,
        type: p.type.wireName,
        ownTransfer: p.ownTransfer,
        counterpartyName: p.merchant ?? '',
        counterpartyKey: p.counterpartyKey,
        counterpartyClass: p.counterpartyClass.wireName,
        // The category of the card wins over the picked one.
        categoryId: p.categoryId ?? categoryId,
        note: _blankToNull(p.note),
        // BR-CHK-08: the notification's post time is the payment time.
        paidAt: p.postTime,
        source: PaymentSource.notification.wireName,
        sourcePackage: p.sourcePackage,
        rawNotificationText: p.rawNotificationText,
        notificationKey: p.notificationKey,
        dedupKey: p.dedupKey,
        captureFormat: p.format == CaptureFormat.unknown ? 'unknown' : 'known',
        edited: p.edited,
        hiddenFromLeaderboards: false,
        createdAt: now,
        updatedAt: now,
        syncState: SyncStates.dirty,
      ),
    );
    return true;
  });

  Future<(String, CounterpartyClass)> _keyAndClass(String? name) async {
    final key = CounterpartyKey.of(name);
    final override = key.isEmpty ? null : await _overrides?.classFor(key);
    return (
      key,
      CounterpartyClassifier.classify(rawName: name, override: override),
    );
  }

  @override
  Future<String> addManual(ManualPaymentInput input) =>
      _db.transaction(() async {
        final id = _ids.newId();
        final name =
            MerchantNormalizer.clean(input.counterpartyName) ??
            _blankToNull(input.counterpartyName);
        final (key, counterpartyClass) = await _keyAndClass(name);
        final now = _clock.nowMs();
        await _outbox.savePayment(
          PaymentRow(
            id: id,
            amount: Money.round(input.amount),
            currency: 'MYR',
            type: input.type.wireName,
            ownTransfer: input.ownTransfer,
            counterpartyName: name ?? '',
            counterpartyKey: key,
            counterpartyClass: counterpartyClass.wireName,
            categoryId: input.categoryId,
            note: _blankToNull(input.note),
            paidAt: input.paidAt,
            source: PaymentSource.manual.wireName,
            dedupKey: 'manual:$id',
            captureFormat: 'known',
            edited: true,
            hiddenFromLeaderboards: false,
            createdAt: now,
            updatedAt: now,
            syncState: SyncStates.dirty,
          ),
        );
        return id;
      });

  @override
  Future<void> importAll(List<Payment> payments) => _db.transaction(() async {
    for (final p in payments) {
      await _outbox.savePayment(rowFromPayment(p));
    }
  });

  @override
  Future<bool> hasDedupKeyPrefix(String prefix) async =>
      await (_db.select(_db.payments)
            ..where((t) => t.dedupKey.like('$prefix%'))
            ..limit(1))
          .getSingleOrNull() !=
      null;

  @override
  Future<Set<String>> dedupKeysWithPrefix(String prefix) async {
    final q = _db.selectOnly(_db.payments)
      ..addColumns([_db.payments.dedupKey])
      ..where(_db.payments.dedupKey.like('$prefix%'));
    return {for (final row in await q.get()) ?row.read(_db.payments.dedupKey)};
  }

  @override
  Future<Undoable?> update(Payment edited, {bool applyToPast = false}) =>
      _db.transaction(() async {
        final existing = await byId(edited.id);
        if (existing == null) return null;
        var next = edited.copyWith(
          amount: Money.round(edited.amount),
          note: _blankToNull(edited.note),
          edited: true,
        );
        if (edited.counterpartyName != existing.counterpartyName) {
          final name = edited.counterpartyName.trim();
          final (key, counterpartyClass) = await _keyAndClass(name);
          next = next.copyWith(
            counterpartyName: name,
            counterpartyKey: key,
            counterpartyClass: counterpartyClass,
          );
        }
        await _outbox.savePayment(rowFromPayment(next));
        final categoryId = next.categoryId;
        if (!applyToPast ||
            categoryId == null ||
            categoryId == existing.categoryId) {
          return null;
        }
        return _applyToPast(next, categoryId);
      });

  Future<List<PaymentRow>> _pastRows(
    String counterpartyKey,
    PaymentType type,
    String categoryId,
    String excludeId,
  ) => _db
      .pastForCounterparty(
        counterpartyKey,
        type.wireName,
        excludeId,
        categoryId,
      )
      .get();

  @override
  Future<int> countPastForCounterparty({
    required String counterpartyKey,
    required PaymentType type,
    required String categoryId,
    required String excludeId,
  }) async =>
      (await _pastRows(counterpartyKey, type, categoryId, excludeId)).length;

  /// BR-CAT-06: the past payments of the counterparty and type get [categoryId].
  /// The Undo puts their categories back.
  Future<Undoable?> _applyToPast(Payment p, String categoryId) async {
    final rows = await _pastRows(p.counterpartyKey, p.type, categoryId, p.id);
    if (rows.isEmpty) return null;
    for (final r in rows) {
      await _outbox.savePayment(r.copyWith(categoryId: Value(categoryId)));
    }
    final before = {for (final r in rows) r.id: r.categoryId};
    return Undoable(
      changed: rows.length,
      undo: () => _db.transaction(() async {
        for (final MapEntry(key: id, value: old) in before.entries) {
          final row = await _db.paymentById(id).getSingleOrNull();
          if (row == null) continue;
          await _outbox.savePayment(row.copyWith(categoryId: Value(old)));
        }
      }),
    );
  }

  @override
  Future<Undoable> recategorise(
    String id,
    String? categoryId, {
    required bool applyToPast,
  }) => _db.transaction(() async {
    final existing = await byId(id);
    if (existing == null) return Undoable(undo: () async {});
    final previous = existing.categoryId;
    await _outbox.savePayment(
      rowFromPayment(existing.copyWith(categoryId: categoryId, edited: true)),
    );
    final past = applyToPast && categoryId != null && categoryId != previous
        ? await _applyToPast(existing, categoryId)
        : null;
    return Undoable(
      changed: past?.changed ?? 0,
      undo: () => _db.transaction(() async {
        await past?.undo();
        final now = await byId(id);
        if (now == null) return;
        await _outbox.savePayment(
          rowFromPayment(now.copyWith(categoryId: previous)),
        );
      }),
    );
  });

  @override
  Future<Undoable?> delete(String id) => _db.transaction(() async {
    final row = await _db.paymentById(id).getSingleOrNull();
    if (row == null || row.deletedAt != null) return null;
    await _outbox.savePayment(row.copyWith(deletedAt: Value(_clock.nowMs())));
    return Undoable(
      changed: 1,
      undo: () => _db.transaction(() async {
        final now = await _db.paymentById(id).getSingleOrNull();
        if (now == null || now.deletedAt == null) return;
        await _outbox.savePayment(now.copyWith(deletedAt: const Value(null)));
      }),
    );
  });

  @override
  Future<void> setOwnTransfer(String id, bool value) =>
      _patch(id, (r) => r.copyWith(ownTransfer: value));

  @override
  Future<void> setHiddenFromLeaderboards(String id, bool value) =>
      _patch(id, (r) => r.copyWith(hiddenFromLeaderboards: value));

  @override
  Future<int> setCounterpartyClass(
    String counterpartyKey,
    CounterpartyClass value,
  ) => _db.transaction(() async {
    if (counterpartyKey.isEmpty) return 0;
    // BR-KEY-02: the user's own setting always wins, for this key from now on.
    await _overrides?.set(counterpartyKey, value);
    final rows =
        await (_db.select(_db.payments)..where(
              (t) =>
                  t.counterpartyKey.equals(counterpartyKey) &
                  t.deletedAt.isNull() &
                  t.counterpartyClass.equals(value.wireName).not(),
            ))
            .get();
    for (final r in rows) {
      await _outbox.savePayment(r.copyWith(counterpartyClass: value.wireName));
    }
    return rows.length;
  });

  Future<void> _patch(String id, PaymentRow Function(PaymentRow) change) =>
      _db.transaction(() async {
        final row = await _db.paymentById(id).getSingleOrNull();
        if (row == null) return;
        await _outbox.savePayment(change(row));
      });

  @override
  Stream<List<String>> watchMostUsedCategoryIds(PaymentType type, int count) =>
      _db
          .mostUsedCategoryIds(type.wireName, count)
          .watch()
          .map((ids) => ids.whereType<String>().toList());
}
