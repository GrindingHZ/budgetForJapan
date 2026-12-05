import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../../../core/database/app_database.dart';
import '../../../../../core/database/sync_entities.dart';
import '../../../../../core/utils/clock.dart';
import '../../../../../core/utils/ids.dart';
import '../../../domain/entities/sync_models.dart';
import '../../../domain/repositories/sync_repositories.dart';
import '../../../domain/rules/sync_rules.dart';
import '../../mappers/sync_mappers.dart';

/// sync_state keys (12.4).
abstract final class SyncStateKeys {
  static const pullCursor = 'pullCursor';
  static const lastPushAt = 'lastPushAt';
  static const lastPullAt = 'lastPullAt';
  static const lastSuccessAt = 'lastSuccessAt';
  static const deviceId = 'deviceId';
}

/// The table of each synced entity: name, key column, soft delete or not.
class _T {
  const _T(this.table, this.key, {required this.softDelete});

  final String table;
  final String key;
  final bool softDelete;
}

const _tables = <String, _T>{
  'payment': _T('payments', 'id', softDelete: true),
  'category': _T('categories', 'id', softDelete: true),
  'plan_targets': _T('plan_targets', 'id', softDelete: false),
  'my_account': _T('my_accounts', 'id', softDelete: true),
  'counterparty_override': _T(
    'counterparty_overrides',
    'counterpartyKey',
    softDelete: false,
  ),
};

/// [SyncStore] on drift (TR-SYN-01..06).
class DriftSyncStore implements SyncStore {
  DriftSyncStore(this._db, {required Clock clock, required IdGenerator ids})
    : _clock = clock,
      _ids = ids;

  final AppDatabase _db;
  final Clock _clock;
  final IdGenerator _ids;

  // ---------------------------------------------------------------- outbox

  static int _payloadUpdatedAt(Map<String, Object?> p) {
    final v = p['updatedAt'];
    return v is String ? SyncMappers.ms(v) : 0;
  }

  @override
  Future<List<OutboxEntry>> pushable(int limit) async {
    final rows =
        await (_db.select(_db.syncOutbox)
              ..where((t) => t.lastError.isNull())
              ..orderBy([(t) => OrderingTerm.asc(t.seq)])
              ..limit(limit))
            .get();
    return [
      for (final r in rows)
        () {
          final payload = (jsonDecode(r.payloadJson) as Map)
              .cast<String, Object?>();
          return OutboxEntry(
            seq: r.seq,
            entity: r.entity,
            entityId: r.entityId,
            op: r.op,
            payload: payload,
            updatedAtMs: _payloadUpdatedAt(payload),
          );
        }(),
    ];
  }

  Future<int?> _currentSeq(String entity, String id) async {
    final row =
        await (_db.select(_db.syncOutbox)
              ..where((t) => t.entity.equals(entity) & t.entityId.equals(id)))
            .getSingleOrNull();
    return row?.seq;
  }

  Future<void> _deleteOutbox(String entity, String id) => (_db.delete(
    _db.syncOutbox,
  )..where((t) => t.entity.equals(entity) & t.entityId.equals(id))).go();

  @override
  Future<void> applyPushResults(
    List<OutboxEntry> sent,
    List<PushResult> results,
  ) async {
    for (var i = 0; i < sent.length && i < results.length; i++) {
      final e = sent[i];
      final r = results[i];
      await _db.transaction(() async {
        final current = await _currentSeq(e.entity, e.entityId);
        final unchanged = SyncRules.markSyncedAfterApplied(
          sentSeq: e.seq,
          currentSeq: current,
        );
        switch (r.status) {
          case PushStatus.applied:
            if (!unchanged) return; // Changed again: the new row goes next.
            await (_db.delete(
              _db.syncOutbox,
            )..where((t) => t.seq.equals(e.seq))).go();
            final t = _tables[e.entity];
            if (t == null) return;
            await _db.customUpdate(
              'UPDATE ${t.table} SET syncState = ? '
              'WHERE ${t.key} = ? AND updatedAt = ?',
              variables: [
                Variable.withString(SyncStates.synced),
                Variable.withString(e.entityId),
                Variable.withInt(e.updatedAtMs),
              ],
            );
          case PushStatus.stale:
            final record = r.record;
            if (unchanged) {
              if (record != null) await _writeServerCopy(record);
              await (_db.delete(
                _db.syncOutbox,
              )..where((t) => t.seq.equals(e.seq))).go();
            } else if (record != null) {
              // Edited again since the push: the newer local edit is kept
              // when it is later (TR-SYN-03 rule).
              await _applyPulledInTx(record);
            }
          case PushStatus.rejected:
            if (!unchanged) return;
            await (_db.update(
              _db.syncOutbox,
            )..where((t) => t.seq.equals(e.seq))).write(
              SyncOutboxCompanion(
                lastError: Value(
                  '${r.errorCode ?? 'UNKNOWN'}\n${r.errorMessage ?? ''}',
                ),
                attempts: Value(
                  (await (_db.select(
                            _db.syncOutbox,
                          )..where((t) => t.seq.equals(e.seq))).getSingle())
                          .attempts +
                      1,
                ),
              ),
            );
        }
      });
    }
  }

  // ------------------------------------------------------------------ pull

  @override
  Future<void> applyPulled(SyncRecord record) =>
      _db.transaction(() => _applyPulledInTx(record));

  Future<({int updatedAt, String syncState})?> _local(_T t, String id) async {
    final row = await _db
        .customSelect(
          'SELECT updatedAt, syncState FROM ${t.table} WHERE ${t.key} = ?',
          variables: [Variable.withString(id)],
        )
        .getSingleOrNull();
    if (row == null) return null;
    return (
      updatedAt: row.read<int>('updatedAt'),
      syncState: row.read<String>('syncState'),
    );
  }

  Future<void> _applyPulledInTx(SyncRecord r) async {
    final t = _tables[r.entity];
    if (t == null) return; // A newer server entity this app does not know.
    final local = await _local(t, r.id);
    if (SyncRules.keepLocal(
      localExists: local != null,
      localDirty: local?.syncState == SyncStates.dirty,
      localUpdatedAtMs: local?.updatedAt ?? 0,
      serverUpdatedAtMs: r.updatedAtMs,
    )) {
      return;
    }
    await _writeServerCopy(r);
    // The local change lost (or there was none): its outbox row goes too.
    await _deleteOutbox(r.entity, r.id);
  }

  /// Writes the server copy as synced. A tombstone sets deletedAt (or
  /// removes a row without soft delete).
  Future<void> _writeServerCopy(SyncRecord r) async {
    final t = _tables[r.entity];
    if (t == null) return;
    if (r.isTombstone) {
      if (t.softDelete) {
        await _db.customUpdate(
          'UPDATE ${t.table} SET deletedAt = ?, updatedAt = ?, syncState = ? '
          'WHERE ${t.key} = ?',
          variables: [
            Variable.withInt(r.deletedAtMs!),
            Variable.withInt(r.updatedAtMs),
            Variable.withString(SyncStates.synced),
            Variable.withString(r.id),
          ],
        );
      } else {
        await _db.customUpdate(
          'DELETE FROM ${t.table} WHERE ${t.key} = ?',
          variables: [Variable.withString(r.id)],
        );
      }
      return;
    }
    switch (r.entity) {
      case 'payment':
        final existing = await (_db.select(
          _db.payments,
        )..where((p) => p.id.equals(r.id))).getSingleOrNull();
        final row = SyncMappers.paymentFromWire(
          id: r.id,
          updatedAtMs: r.updatedAtMs,
          deletedAtMs: null,
          data: r.data,
          existing: existing,
        );
        // TC-SYN-08: the same payment saved on this phone before sign-in
        // (same dedupKey, another id) merges into the server's copy.
        final twins =
            await (_db.select(_db.payments)..where(
                  (p) =>
                      p.dedupKey.equals(row.dedupKey) & p.id.equals(r.id).not(),
                ))
                .get();
        for (final twin in twins) {
          await (_db.delete(
            _db.payments,
          )..where((p) => p.id.equals(twin.id))).go();
          await _deleteOutbox('payment', twin.id);
        }
        await _db
            .into(_db.payments)
            .insertOnConflictUpdate(row.toCompanion(false));
      case 'category':
        final existing = await (_db.select(
          _db.categories,
        )..where((c) => c.id.equals(r.id))).getSingleOrNull();
        final row = SyncMappers.categoryFromWire(
          id: r.id,
          updatedAtMs: r.updatedAtMs,
          deletedAtMs: null,
          data: r.data,
          existing: existing,
        );
        await _db
            .into(_db.categories)
            .insertOnConflictUpdate(row.toCompanion(false));
      case 'plan_targets':
        final row = SyncMappers.planTargetsFromWire(
          id: r.id,
          updatedAtMs: r.updatedAtMs,
          data: r.data,
        );
        await _db
            .into(_db.planTargets)
            .insertOnConflictUpdate(row.toCompanion(false));
      case 'my_account':
        final row = SyncMappers.myAccountFromWire(
          id: r.id,
          updatedAtMs: r.updatedAtMs,
          deletedAtMs: null,
          data: r.data,
        );
        await _db
            .into(_db.myAccounts)
            .insertOnConflictUpdate(row.toCompanion(false));
      case 'counterparty_override':
        final row = SyncMappers.counterpartyOverrideFromWire(
          id: r.id,
          updatedAtMs: r.updatedAtMs,
          data: r.data,
        );
        await _db
            .into(_db.counterpartyOverrides)
            .insertOnConflictUpdate(row.toCompanion(false));
    }
  }

  @override
  Future<void> reconcileAfterFullPull(Map<String, Set<String>> seen) =>
      _db.transaction(() async {
        final now = _clock.nowMs();
        for (final MapEntry(key: entity, value: t) in _tables.entries) {
          if (entity == 'plan_targets') continue;
          final ids = seen[entity] ?? const <String>{};
          // Untouched defaults (updatedAt 0) were never on the server.
          final rows = await _db
              .customSelect(
                'SELECT ${t.key} AS k FROM ${t.table} '
                "WHERE syncState = 'synced' AND updatedAt > 0"
                '${t.softDelete ? ' AND deletedAt IS NULL' : ''}',
              )
              .get();
          for (final row in rows) {
            final k = row.read<String>('k');
            if (ids.contains(k)) continue;
            if (t.softDelete) {
              await _db.customUpdate(
                'UPDATE ${t.table} SET deletedAt = ? WHERE ${t.key} = ?',
                variables: [Variable.withInt(now), Variable.withString(k)],
              );
            } else {
              await _db.customUpdate(
                'DELETE FROM ${t.table} WHERE ${t.key} = ?',
                variables: [Variable.withString(k)],
              );
            }
          }
        }
      });

  // ------------------------------------------------------------ sync_state

  Future<String?> _get(String key) async => (await (_db.select(
    _db.syncState,
  )..where((s) => s.key.equals(key))).getSingleOrNull())?.value;

  Future<void> _put(String key, String? value) async {
    if (value == null) {
      await (_db.delete(_db.syncState)..where((s) => s.key.equals(key))).go();
    } else {
      await _db
          .into(_db.syncState)
          .insertOnConflictUpdate(SyncStateRow(key: key, value: value));
    }
  }

  @override
  Future<String?> cursor() => _get(SyncStateKeys.pullCursor);

  @override
  Future<void> setCursor(String? cursor) =>
      _put(SyncStateKeys.pullCursor, cursor);

  Future<String>? _deviceId;

  /// Made once; concurrent callers (and the other isolates) get the same id:
  /// the first insert wins and everyone reads it back.
  @override
  Future<String> deviceId() => _deviceId ??=
      () async {
        final id = await _get(SyncStateKeys.deviceId);
        if (id != null) return id;
        await _db
            .into(_db.syncState)
            .insert(
              SyncStateRow(key: SyncStateKeys.deviceId, value: _ids.newId()),
              mode: InsertMode.insertOrIgnore,
            );
        return (await _get(SyncStateKeys.deviceId))!;
      }().catchError((Object e, StackTrace st) {
        _deviceId = null;
        Error.throwWithStackTrace(e, st);
      });

  String _ms(DateTime at) => at.millisecondsSinceEpoch.toString();

  @override
  Future<void> markPushed(DateTime at) =>
      _put(SyncStateKeys.lastPushAt, _ms(at));

  @override
  Future<void> markPulled(DateTime at) =>
      _put(SyncStateKeys.lastPullAt, _ms(at));

  @override
  Future<void> markSuccess(DateTime at) =>
      _put(SyncStateKeys.lastSuccessAt, _ms(at));

  static const _statusSql =
      'SELECT '
      '(SELECT COUNT(*) FROM sync_outbox WHERE lastError IS NULL) AS pending, '
      '(SELECT COUNT(*) FROM sync_outbox WHERE lastError IS NOT NULL) AS issues, '
      "(SELECT value FROM sync_state WHERE \"key\" = 'lastPushAt') AS lastPush, "
      "(SELECT value FROM sync_state WHERE \"key\" = 'lastPullAt') AS lastPull, "
      "(SELECT value FROM sync_state WHERE \"key\" = 'lastSuccessAt') AS lastOk";

  static DateTime? _time(String? v) {
    final ms = v == null ? null : int.tryParse(v);
    return ms == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);
  }

  SyncStatus _status(QueryRow r) => SyncStatus(
    pending: r.read<int>('pending'),
    issues: r.read<int>('issues'),
    lastPushAt: _time(r.readNullable<String>('lastPush')),
    lastPullAt: _time(r.readNullable<String>('lastPull')),
    lastSuccessAt: _time(r.readNullable<String>('lastOk')),
  );

  Selectable<QueryRow> get _statusQuery =>
      _db.customSelect(_statusSql, readsFrom: {_db.syncOutbox, _db.syncState});

  @override
  Stream<SyncStatus> watchStatus() => _statusQuery.watchSingle().map(_status);

  @override
  Future<SyncStatus> status() async => _status(await _statusQuery.getSingle());

  @override
  Stream<List<SyncIssue>> watchIssues() =>
      (_db.select(_db.syncOutbox)
            ..where((t) => t.lastError.isNotNull())
            ..orderBy([(t) => OrderingTerm.asc(t.seq)]))
          .watch()
          .map(
            (rows) => [
              for (final r in rows)
                () {
                  final parts = r.lastError!.split('\n');
                  return SyncIssue(
                    seq: r.seq,
                    entity: r.entity,
                    entityId: r.entityId,
                    op: r.op,
                    errorCode: parts.first,
                    errorMessage: parts.skip(1).join('\n'),
                    enqueuedAtMs: r.enqueuedAt,
                    attempts: r.attempts,
                  );
                }(),
            ],
          );

  @override
  Future<void> retryIssue(int seq) =>
      (_db.update(_db.syncOutbox)..where((t) => t.seq.equals(seq))).write(
        const SyncOutboxCompanion(lastError: Value(null)),
      );

  @override
  Future<void> discardIssue(int seq) => _db.transaction(() async {
    final row = await (_db.select(
      _db.syncOutbox,
    )..where((t) => t.seq.equals(seq))).getSingleOrNull();
    if (row == null) return;
    await (_db.delete(_db.syncOutbox)..where((t) => t.seq.equals(seq))).go();
    final t = _tables[row.entity];
    if (t == null) return;
    // Not sent any more: the phone keeps its copy until the server sends a newer one.
    await _db.customUpdate(
      'UPDATE ${t.table} SET syncState = ? WHERE ${t.key} = ?',
      variables: [
        Variable.withString(SyncStates.synced),
        Variable.withString(row.entityId),
      ],
    );
  });

  @override
  Stream<void> outboxChanges() => _db
      .tableUpdates(
        TableUpdateQuery.onTable(
          _db.syncOutbox,
          limitUpdateKind: UpdateKind.insert,
        ),
      )
      .map((_) {});
}

/// [LocalAccountData] on drift (BR-ACC-06/07).
class DriftLocalAccountData implements LocalAccountData {
  DriftLocalAccountData(
    this._db, {
    required Clock clock,
    required IdGenerator ids,
    List<Future<void> Function()> alsoRemove = const [],
  }) : _clock = clock,
       _ids = ids,
       _alsoRemove = alsoRemove;

  final AppDatabase _db;
  final Clock _clock;
  final IdGenerator _ids;

  /// Account data kept outside the database (post links in preferences).
  final List<Future<void> Function()> _alsoRemove;

  @override
  Future<bool> hasData() async {
    final r = await _db
        .customSelect(
          'SELECT '
          'EXISTS(SELECT 1 FROM payments) OR '
          'EXISTS(SELECT 1 FROM pending_payments) OR '
          'EXISTS(SELECT 1 FROM my_accounts) OR '
          'EXISTS(SELECT 1 FROM counterparty_overrides) OR '
          'EXISTS(SELECT 1 FROM categories WHERE isDefault = 0 OR updatedAt > 0) OR '
          'EXISTS(SELECT 1 FROM plan_targets WHERE updatedAt > 0) OR '
          'EXISTS(SELECT 1 FROM sync_outbox) AS has',
        )
        .getSingle();
    return r.read<bool>('has');
  }

  Future<void> _resetSyncState() async {
    await (_db.delete(_db.syncState)..where(
          (s) => s.key.isIn([
            SyncStateKeys.pullCursor,
            SyncStateKeys.lastPushAt,
            SyncStateKeys.lastPullAt,
            SyncStateKeys.lastSuccessAt,
          ]),
        ))
        .go();
  }

  @override
  Future<void> removeAll() async {
    await _db.transaction(() async {
      await _db.delete(_db.payments).go();
      await _db.delete(_db.pendingPayments).go();
      await _db.delete(_db.droppedNotifications).go();
      await _db.delete(_db.myAccounts).go();
      await _db.delete(_db.counterpartyOverrides).go();
      await _db.delete(_db.categories).go();
      await _db.delete(_db.planTargets).go();
      await _db.delete(_db.syncOutbox).go();
      await _db.delete(_db.suggestionCache).go();
      await _db.delete(_db.suggestionLookupQueue).go();
      await _db.delete(_db.templateFeedback).go();
      await _resetSyncState();
      await seedDefaults(_db);
    });
    for (final remove in _alsoRemove) {
      await remove();
    }
  }

  @override
  Future<void> prepareMergeIntoNewAccount() => _db.transaction(() async {
    final now = _clock.nowMs();
    await _db.delete(_db.syncOutbox).go();
    // Tombstones of the other account are not merged.
    await (_db.delete(
      _db.payments,
    )..where((p) => p.deletedAt.isNotNull())).go();
    await (_db.delete(
      _db.myAccounts,
    )..where((a) => a.deletedAt.isNotNull())).go();
    await (_db.delete(
      _db.categories,
    )..where((c) => c.deletedAt.isNotNull() & c.isDefault.equals(false))).go();

    Future<void> enqueue(
      SyncEntity e,
      String id,
      int updatedAt,
      bool deleted,
      Map<String, Object?> data,
    ) => _db
        .into(_db.syncOutbox)
        .insert(
          SyncOutboxCompanion.insert(
            entity: e.wireName,
            entityId: id,
            op: deleted ? OutboxOp.delete.wireName : OutboxOp.upsert.wireName,
            payloadJson: jsonEncode(
              SyncMappers.change(
                entity: e,
                id: id,
                updatedAtMs: updatedAt,
                deleted: deleted,
                data: data,
              ),
            ),
            enqueuedAt: now,
          ),
          mode: InsertMode.insertOrReplace,
        );

    for (final p in await _db.select(_db.payments).get()) {
      final row = p.copyWith(id: _ids.newId(), syncState: SyncStates.dirty);
      await (_db.delete(_db.payments)..where((x) => x.id.equals(p.id))).go();
      await _db.into(_db.payments).insert(row.toCompanion(false));
      await enqueue(
        SyncEntity.payment,
        row.id,
        row.updatedAt,
        false,
        SyncMappers.paymentToWire(row),
      );
    }
    for (final c in await (_db.select(
      _db.categories,
    )..where((c) => c.updatedAt.isBiggerThanValue(0))).get()) {
      await _markDirty('categories', 'id', c.id);
      await enqueue(
        SyncEntity.category,
        c.id,
        c.updatedAt,
        c.deletedAt != null,
        SyncMappers.categoryToWire(c),
      );
    }
    for (final t in await (_db.select(
      _db.planTargets,
    )..where((t) => t.updatedAt.isBiggerThanValue(0))).get()) {
      await _markDirty('plan_targets', 'id', t.id);
      await enqueue(
        SyncEntity.planTargets,
        t.id,
        t.updatedAt,
        false,
        SyncMappers.planTargetsToWire(t),
      );
    }
    for (final a in await _db.select(_db.myAccounts).get()) {
      await _markDirty('my_accounts', 'id', a.id);
      await enqueue(
        SyncEntity.myAccount,
        a.id,
        a.updatedAt,
        false,
        SyncMappers.myAccountToWire(a),
      );
    }
    for (final o in await _db.select(_db.counterpartyOverrides).get()) {
      await _markDirty(
        'counterparty_overrides',
        'counterpartyKey',
        o.counterpartyKey,
      );
      await enqueue(
        SyncEntity.counterpartyOverride,
        o.counterpartyKey,
        o.updatedAt,
        false,
        SyncMappers.counterpartyOverrideToWire(o),
      );
    }
    await _resetSyncState();
  });

  Future<void> _markDirty(String table, String key, String id) =>
      _db.customUpdate(
        'UPDATE $table SET syncState = ? WHERE $key = ?',
        variables: [
          Variable.withString(SyncStates.dirty),
          Variable.withString(id),
        ],
      );
}
