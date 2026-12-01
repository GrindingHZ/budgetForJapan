/// The synced entities (TR-SYN-01) and their wire names.
enum SyncEntity {
  payment('payment'),
  category('category'),
  planTargets('plan_targets'),
  myAccount('my_account'),
  counterpartyOverride('counterparty_override');

  const SyncEntity(this.wireName);

  final String wireName;

  static SyncEntity fromWire(String v) => values.firstWhere(
    (e) => e.wireName == v,
    orElse: () => throw ArgumentError('Unknown SyncEntity: $v'),
  );
}

/// The outbox operation.
enum OutboxOp {
  upsert,
  delete;

  String get wireName => name;
}

/// The syncState column values.
abstract final class SyncStates {
  static const dirty = 'dirty';
  static const synced = 'synced';
}
