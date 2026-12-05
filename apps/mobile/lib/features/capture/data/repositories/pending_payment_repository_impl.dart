import 'package:drift/drift.dart';

import '../../../../core/config/constants.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/database/dedup_checks.dart';
import '../../../../core/utils/clock.dart';
import '../../../../core/utils/ids.dart';
import '../../../../core/utils/money.dart';
import '../../../payments/domain/entities/payment_type.dart';
import '../../domain/entities/ai_reading.dart';
import '../../domain/entities/capture_input.dart';
import '../../domain/entities/waiting_payment.dart';
import '../../domain/repositories/my_accounts_repository.dart';
import '../../domain/repositories/pending_payment_repository.dart';
import '../../domain/rules/counterparty_classifier.dart';
import '../../domain/rules/counterparty_key.dart';
import '../../domain/rules/dedup_key_generator.dart';
import '../mappers/waiting_payment_mapper.dart';

/// The waiting payments on drift. A port of Koban `PendingPaymentRepository`.
class PendingPaymentRepositoryImpl implements PendingPaymentRepository {
  PendingPaymentRepositoryImpl(
    this._db, {
    required Clock clock,
    required IdGenerator ids,
    CounterpartyOverrideRepository? overrides,
  }) : _clock = clock,
       _ids = ids,
       _overrides = overrides;

  final AppDatabase _db;
  final Clock _clock;
  final IdGenerator _ids;
  final CounterpartyOverrideRepository? _overrides;

  @override
  Future<String?> capture(CaptureInput input) {
    final parsed = input.parsed;
    final amount = Money.round(parsed.amount);
    final type = paymentTypeOf(parsed.transactionType);
    final dedupKey = DedupKeyGenerator.generate(
      packageName: input.sourcePackage,
      amount: amount,
      merchant: parsed.merchant,
      postTime: input.postTime,
    );
    final now = _clock.nowMs();

    return _db.transaction(() async {
      // TR-CAP-01: the delete is a write. It takes the database lock first,
      // so the checks below do not race the other isolate's connection.
      await _db.deleteDroppedBefore(
        now - AppConstants.dropMemory.inMilliseconds,
      );

      // BR-DUP-01…03 against saved payments.
      if (await _db.hasPaymentFor(
        amount: amount,
        type: type.wireName,
        merchant: parsed.merchant,
        postTime: input.postTime,
        dedupKey: dedupKey,
        notificationKey: input.notificationKey,
      )) {
        return null;
      }
      // BR-DUP-01/02 against waiting payments.
      if (await _db
              .findPendingByKeys(
                dedupKey,
                input.notificationKey,
                input.postTime,
              )
              .getSingleOrNull() !=
          null) {
        return null;
      }
      // BR-DUP-03 against waiting payments.
      final sameAmountWaiting = await _db
          .findPendingByAmountInWindow(
            amount,
            type.wireName,
            type == PaymentType.received ? 1 : 0,
            parsed.merchant,
            input.postTime - amountDedupWindowMs,
            input.postTime + amountDedupWindowMs,
          )
          .getSingleOrNull();
      if (sameAmountWaiting != null) return null;
      // BR-DUP-04: swiped away in the last 30 days.
      if (await _db
              .findDropped(
                dedupKey,
                dropKey(input.notificationKey, input.postTime),
              )
              .getSingleOrNull() !=
          null) {
        return null;
      }
      final id = await _insertCard(input, dedupKey, now);
      if (input.enqueueLookup) await _enqueueLookup(input, type, now);
      return id;
    });
  }

  @override
  Future<String> forceCapture(CaptureInput input) => _db.transaction(
    () => _insertCard(
      input,
      '$forcedDedupPrefix${_ids.newId()}',
      _clock.nowMs(),
      forced: true,
    ),
  );

  Future<String> _insertCard(
    CaptureInput input,
    String dedupKey,
    int now, {
    bool forced = false,
  }) async {
    final parsed = input.parsed;
    final id = _ids.newId();
    await _db
        .into(_db.pendingPayments)
        .insert(
          PendingPaymentsCompanion.insert(
            id: id,
            amount: Money.round(parsed.amount),
            currency: parsed.currency,
            merchant: Value(parsed.merchant),
            transactionType: paymentTypeOf(parsed.transactionType).wireName,
            sourcePackage: input.sourcePackage,
            rawNotificationText: input.rawText,
            notificationPostTime: input.postTime,
            notificationKey: Value(forced ? null : input.notificationKey),
            dedupKey: dedupKey,
            format: formatToDb(input.format),
            createdAt: now,
            directionUnclear: Value(!parsed.directionClear),
            counterpartyKey: Value(input.counterpartyKey),
            counterpartyClass: Value(input.counterpartyClass.wireName),
            ownTransfer: Value(input.ownTransfer),
            categoryHint: Value(input.categoryHint),
            notificationTitle: Value(input.title),
            channel: Value(input.channel),
            aiStatus: Value(
              input.ai != null
                  ? AiReadStatus.done.wireName
                  : input.sendToAi
                  ? AiReadStatus.pending.wireName
                  : AiReadStatus.skipped.wireName,
            ),
          ),
        );
    final ai = input.ai;
    if (ai != null) {
      await (_db.update(
        _db.pendingPayments,
      )..where((t) => t.id.equals(id))).write(aiReadingColumns(ai));
    }
    return id;
  }

  /// 12.3 (new): a business key waits for a server lookup. One row per key and type.
  Future<void> _enqueueLookup(CaptureInput input, PaymentType type, int now) =>
      _db
          .into(_db.suggestionLookupQueue)
          .insert(
            SuggestionLookupQueueCompanion.insert(
              counterpartyKey: input.counterpartyKey,
              type: type.wireName,
              enqueuedAt: now,
            ),
            mode: InsertMode.insertOrIgnore,
          );

  @override
  Stream<List<WaitingPayment>> watchWaiting() => _db
      .observePending()
      .watch()
      .map((rows) => [for (final r in rows) waitingFromRow(r)]);

  @override
  Future<List<WaitingPayment>> waiting() async => [
    for (final r in await _db.observePending().get()) waitingFromRow(r),
  ];

  @override
  Future<WaitingPayment?> byId(String id) async {
    final row = await (_db.select(
      _db.pendingPayments,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    return row == null ? null : waitingFromRow(row);
  }

  @override
  Future<void> update(WaitingPayment p) async {
    final before = await byId(p.id);
    final amount = Money.round(p.amount);
    var key = p.counterpartyKey;
    var counterpartyClass = p.counterpartyClass;
    if (before != null && before.merchant != p.merchant) {
      // A new name: a new key (BR-KEY-01), and a class from the words or the
      // user's own setting (BR-KEY-02; the rule's kind no longer applies).
      key = CounterpartyKey.of(p.merchant);
      counterpartyClass = CounterpartyClassifier.classify(
        rawName: p.merchant,
        override: key.isEmpty ? null : await _overrides?.classFor(key),
      );
    }
    final edited = p.copyWith(
      amount: amount,
      // A forced card keeps its key, so an edit does not bring the duplicate check back.
      dedupKey: p.dedupKey.startsWith(forcedDedupPrefix)
          ? p.dedupKey
          : DedupKeyGenerator.generate(
              packageName: p.sourcePackage,
              amount: amount,
              merchant: p.merchant,
              postTime: p.postTime,
            ),
      edited: true,
      counterpartyKey: key,
      counterpartyClass: counterpartyClass,
    );
    await (_db.update(
      _db.pendingPayments,
    )..where((t) => t.id.equals(p.id))).write(editableFromWaiting(edited));
  }

  @override
  Future<void> delete(String id) =>
      (_db.delete(_db.pendingPayments)..where((t) => t.id.equals(id))).go();

  @override
  Future<void> drop(WaitingPayment p) => _db.transaction(() async {
    await _db
        .into(_db.droppedNotifications)
        .insert(
          DroppedNotificationRow(
            dedupKey: p.dedupKey,
            notificationKey: dropKey(p.notificationKey, p.postTime),
            droppedAt: _clock.nowMs(),
          ),
          mode: InsertMode.insertOrReplace,
        );
    await delete(p.id);
  });

  @override
  Future<CardOutcome?> outcomeOf(String notificationKey, int postTime) async {
    if (await _db
            .findPendingByKeys('', notificationKey, postTime)
            .getSingleOrNull() !=
        null) {
      return null;
    }
    if (await _db
            .findPaymentByNotificationKey(notificationKey, postTime)
            .getSingleOrNull() !=
        null) {
      return CardOutcome.saved;
    }
    final dropped = await _db
        .findDropped('', dropKey(notificationKey, postTime))
        .getSingleOrNull();
    return dropped == null ? null : CardOutcome.notPayment;
  }
}
