import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../../../core/database/app_database.dart';
import '../../../../payments/domain/entities/payment_type.dart';
import '../../../domain/entities/suggestion_inputs.dart';
import '../../../domain/repositories/suggestion_repositories.dart';
import '../../models/lookup_dto.dart';

/// TR-SUG-02, exactly: one query on idx_payments_memory (counterpartyKey, type, paidAt).
const memorySql = '''
SELECT categoryId, COUNT(*) AS n, MAX(paidAt) AS lastAt
FROM payments
WHERE counterpartyKey = ?1 AND type = ?2
  AND ownTransfer = 0 AND deletedAt IS NULL AND categoryId IS NOT NULL
  AND paidAt >= ?3
GROUP BY categoryId''';

/// Personal memory on drift, in the UI isolate (TR-SUG-02).
class DriftSuggestionMemory implements SuggestionMemorySource {
  DriftSuggestionMemory(this._db);

  final AppDatabase _db;

  @override
  Stream<List<MemoryRow>> watch(String key, PaymentType type, int sinceMs) {
    if (key.isEmpty) return Stream.value(const []);
    return _db
        .customSelect(
          memorySql,
          variables: [
            Variable.withString(key),
            Variable.withString(type.wireName),
            Variable.withInt(sinceMs),
          ],
          readsFrom: {_db.payments},
        )
        .watch()
        .map(
          (rows) => [
            for (final r in rows)
              MemoryRow(
                categoryId: r.read<String>('categoryId'),
                count: r.read<int>('n'),
                lastAt: r.read<int>('lastAt'),
              ),
          ],
        );
  }
}

/// suggestion_cache and suggestion_lookup_queue on drift (12.4, TR-SUG-03).
class DriftSuggestionCache implements SuggestionCacheStore {
  DriftSuggestionCache(this._db);

  final AppDatabase _db;

  static LookupAnswer answerFromRow(SuggestionCacheRow r) {
    final crowdJson = r.crowdJson;
    final aiId = r.aiCategoryId;
    final aiConfidence = r.aiConfidence;
    return LookupAnswer(
      key: r.counterpartyKey,
      type: PaymentType.fromWire(r.type),
      crowd: crowdJson == null
          ? null
          : LookupDto.crowdFromJson(jsonDecode(crowdJson)),
      ai: aiId == null || aiConfidence == null
          ? null
          : AiGuess(canonicalId: aiId, confidence: aiConfidence),
    );
  }

  @override
  Stream<LookupAnswer?> watch(String key, PaymentType type, int freshSinceMs) {
    final q = _db.select(_db.suggestionCache)
      ..where(
        (t) =>
            t.counterpartyKey.equals(key) &
            t.type.equals(type.wireName) &
            t.fetchedAt.isBiggerOrEqualValue(freshSinceMs),
      );
    return q.watchSingleOrNull().map(
      (r) => r == null ? null : answerFromRow(r),
    );
  }

  @override
  Future<Set<LookupItem>> fresh(
    Iterable<LookupItem> items,
    int freshSinceMs,
  ) async {
    final keys = {for (final i in items) i.key};
    if (keys.isEmpty) return const {};
    final rows =
        await (_db.select(_db.suggestionCache)..where(
              (t) =>
                  t.counterpartyKey.isIn(keys) &
                  t.fetchedAt.isBiggerOrEqualValue(freshSinceMs),
            ))
            .get();
    final cached = {
      for (final r in rows)
        LookupItem(r.counterpartyKey, PaymentType.fromWire(r.type)),
    };
    return {
      for (final i in items)
        if (cached.contains(i)) i,
    };
  }

  @override
  Future<List<LookupItem>> queued() async {
    final rows = await (_db.select(
      _db.suggestionLookupQueue,
    )..orderBy([(t) => OrderingTerm.asc(t.enqueuedAt)])).get();
    return [
      for (final r in rows)
        LookupItem(r.counterpartyKey, PaymentType.fromWire(r.type)),
    ];
  }

  @override
  Future<void> store(
    List<LookupItem> asked,
    List<LookupAnswer> answers,
    int fetchedAtMs,
  ) => _db.transaction(() async {
    final byItem = {for (final a in answers) LookupItem(a.key, a.type): a};
    for (final item in asked) {
      final a = byItem[item];
      // An item with no answer is cached empty, so it is not asked again for 7 days.
      await _db
          .into(_db.suggestionCache)
          .insertOnConflictUpdate(
            SuggestionCacheCompanion.insert(
              counterpartyKey: item.key,
              type: item.type.wireName,
              crowdJson: Value(
                a?.crowd == null
                    ? null
                    : jsonEncode(LookupDto.crowdToJson(a!.crowd!)),
              ),
              aiCategoryId: Value(a?.ai?.canonicalId),
              aiConfidence: Value(a?.ai?.confidence),
              fetchedAt: fetchedAtMs,
            ),
          );
    }
    await dequeue(asked);
  });

  @override
  Future<void> dequeue(Iterable<LookupItem> items) async {
    for (final i in items) {
      await (_db.delete(_db.suggestionLookupQueue)..where(
            (t) =>
                t.counterpartyKey.equals(i.key) &
                t.type.equals(i.type.wireName),
          ))
          .go();
    }
  }
}
