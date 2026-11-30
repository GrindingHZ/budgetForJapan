import 'package:drift/drift.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/outbox_writer.dart';
import '../../../../core/database/sync_entities.dart';
import '../../../../core/utils/clock.dart';
import '../../../../core/utils/ids.dart';
import '../../domain/entities/my_account.dart';
import '../../domain/repositories/my_accounts_repository.dart';
import '../../domain/rules/counterparty_class.dart';
import '../../domain/rules/counterparty_key.dart';
import '../../domain/rules/merchant_normalizer.dart';

/// My accounts on drift. Writes go through the outbox (TR-SYN-01).
class MyAccountsRepositoryImpl implements MyAccountsRepository {
  MyAccountsRepositoryImpl(
    this._db,
    this._outbox, {
    required Clock clock,
    required IdGenerator ids,
  }) : _clock = clock,
       _ids = ids;

  final AppDatabase _db;
  final OutboxWriter _outbox;
  final Clock _clock;
  final IdGenerator _ids;

  SimpleSelectStatement<MyAccounts, MyAccountRow> _live() =>
      _db.select(_db.myAccounts)
        ..where((t) => t.deletedAt.isNull())
        ..orderBy([(t) => OrderingTerm.asc(t.label)]);

  @override
  Stream<List<MyAccount>> watchAll() =>
      _live().watch().map((rows) => rows.map(_toDomain).toList());

  @override
  Future<Set<String>> keys() async => {
    for (final r in await _live().get()) r.counterpartyKey,
  };

  @override
  Future<MyAccount?> add(String label) => _db.transaction(() async {
    final cleaned = MerchantNormalizer.clean(label) ?? label.trim();
    final key = CounterpartyKey.of(cleaned);
    if (key.isEmpty || (await keys()).contains(key)) return null;
    final row = await _outbox.saveMyAccount(
      MyAccountRow(
        id: _ids.newId(),
        counterpartyKey: key,
        label: cleaned,
        updatedAt: _clock.nowMs(),
        syncState: SyncStates.dirty,
      ),
    );
    return _toDomain(row);
  });

  @override
  Future<void> remove(String id) => _db.transaction(() async {
    final row = await (_db.select(
      _db.myAccounts,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    if (row == null || row.deletedAt != null) return;
    await _outbox.saveMyAccount(row.copyWith(deletedAt: Value(_clock.nowMs())));
  });

  MyAccount _toDomain(MyAccountRow r) =>
      MyAccount(id: r.id, counterpartyKey: r.counterpartyKey, label: r.label);
}

/// The shop/person settings on drift. Writes go through the outbox (TR-SYN-01).
class CounterpartyOverrideRepositoryImpl
    implements CounterpartyOverrideRepository {
  CounterpartyOverrideRepositoryImpl(
    this._db,
    this._outbox, {
    required Clock clock,
  }) : _clock = clock;

  final AppDatabase _db;
  final OutboxWriter _outbox;
  final Clock _clock;

  @override
  Future<CounterpartyClass?> classFor(String counterpartyKey) async {
    final row =
        await (_db.select(_db.counterpartyOverrides)
              ..where((t) => t.counterpartyKey.equals(counterpartyKey)))
            .getSingleOrNull();
    return row == null
        ? null
        : CounterpartyClass.fromWire(row.counterpartyClass);
  }

  @override
  Future<Map<String, CounterpartyClass>> all() async => {
    for (final r in await _db.select(_db.counterpartyOverrides).get())
      r.counterpartyKey: CounterpartyClass.fromWire(r.counterpartyClass),
  };

  @override
  Future<void> set(String counterpartyKey, CounterpartyClass value) =>
      _outbox.saveCounterpartyOverride(
        CounterpartyOverrideRow(
          counterpartyKey: counterpartyKey,
          counterpartyClass: value.wireName,
          updatedAt: _clock.nowMs(),
          syncState: SyncStates.dirty,
        ),
      );
}
