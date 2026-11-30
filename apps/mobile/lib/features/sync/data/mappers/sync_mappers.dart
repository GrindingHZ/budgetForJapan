import '../../../../core/database/app_database.dart';
import '../../../../core/database/outbox_writer.dart' as wire;
import '../../../../core/database/sync_entities.dart';
import '../../../../core/utils/money.dart';

/// Entity ↔ wire mappers of the synced entities (spec 12.6, the API
/// `*SyncDataDto`s). Row → wire is the OutboxWriter's (the push payload);
/// wire → row is here. Money is a 2-place string ("12.50"), times are ISO-8601
/// UTC, the counterparty override wire key `class` is the local
/// `counterpartyClass`.
abstract final class SyncMappers {
  static Map<String, Object?> paymentToWire(PaymentRow r) =>
      wire.paymentData(r);
  static Map<String, Object?> categoryToWire(CategoryRow r) =>
      wire.categoryData(r);
  static Map<String, Object?> planTargetsToWire(PlanTargetRow r) =>
      wire.planTargetsData(r);
  static Map<String, Object?> myAccountToWire(MyAccountRow r) =>
      wire.myAccountData(r);
  static Map<String, Object?> counterpartyOverrideToWire(
    CounterpartyOverrideRow r,
  ) => wire.counterpartyOverrideData(r);

  /// "2026-11-30T04:12:09.120Z" → ms since 1970.
  static int ms(String iso) => DateTime.parse(iso).millisecondsSinceEpoch;

  static int? msOrNull(Object? iso) => iso is String ? ms(iso) : null;

  static String iso(int ms) => wire.isoUtc(ms);

  static String _s(Map<String, Object?> d, String k, [String def = '']) =>
      d[k] is String ? d[k]! as String : def;

  static String? _sn(Map<String, Object?> d, String k) =>
      d[k] is String ? d[k]! as String : null;

  static bool _b(Map<String, Object?> d, String k, [bool def = false]) =>
      d[k] is bool ? d[k]! as bool : def;

  static int _i(Map<String, Object?> d, String k, [int def = 0]) =>
      d[k] is num ? (d[k]! as num).toInt() : def;

  /// A pulled or stale payment. Fields the server does not send keep the
  /// local value ([existing]): notificationKey, createdAt.
  static PaymentRow paymentFromWire({
    required String id,
    required int updatedAtMs,
    required int? deletedAtMs,
    required Map<String, Object?> data,
    PaymentRow? existing,
  }) => PaymentRow(
    id: id,
    amount: Money.fromText(_s(data, 'amount', '0')),
    currency: _s(data, 'currency', Money.currency),
    type: _s(data, 'type', 'spent'),
    ownTransfer: _b(data, 'ownTransfer'),
    counterpartyName: _s(data, 'counterpartyName'),
    counterpartyKey: _s(data, 'counterpartyKey'),
    counterpartyClass: _s(data, 'counterpartyClass', 'unknown'),
    categoryId: _sn(data, 'categoryId'),
    note: _sn(data, 'note'),
    paidAt: msOrNull(data['paidAt']) ?? existing?.paidAt ?? updatedAtMs,
    source: _s(data, 'source', 'manual'),
    sourcePackage: _sn(data, 'sourcePackage'),
    rawNotificationText: _sn(data, 'rawNotificationText'),
    notificationKey: _sn(data, 'notificationKey') ?? existing?.notificationKey,
    dedupKey: _s(data, 'dedupKey', existing?.dedupKey ?? id),
    captureFormat: _s(data, 'captureFormat', 'known'),
    edited: _b(data, 'edited'),
    hiddenFromLeaderboards: _b(data, 'hiddenFromLeaderboards'),
    createdAt:
        msOrNull(data['createdAt']) ?? existing?.createdAt ?? updatedAtMs,
    updatedAt: updatedAtMs,
    deletedAt: deletedAtMs,
    syncState: SyncStates.synced,
  );

  static CategoryRow categoryFromWire({
    required String id,
    required int updatedAtMs,
    required int? deletedAtMs,
    required Map<String, Object?> data,
    CategoryRow? existing,
  }) => CategoryRow(
    id: id,
    name: _s(data, 'name', existing?.name ?? id),
    type: _s(data, 'type', existing?.type ?? 'spent'),
    bucket: _sn(data, 'bucket'),
    countsAsIncome: _b(data, 'countsAsIncome'),
    canonicalId: _sn(data, 'canonicalId'),
    colorHex: _s(data, 'colorHex', existing?.colorHex ?? '#9E9E9E'),
    isDefault: _b(data, 'isDefault', existing?.isDefault ?? false),
    archived: _b(data, 'archived'),
    sortOrder: _i(data, 'sortOrder', existing?.sortOrder ?? 0),
    updatedAt: updatedAtMs,
    deletedAt: deletedAtMs,
    syncState: SyncStates.synced,
  );

  static PlanTargetRow planTargetsFromWire({
    required String id,
    required int updatedAtMs,
    required Map<String, Object?> data,
  }) => PlanTargetRow(
    id: id,
    needsPct: _i(data, 'needsPct'),
    wantsPct: _i(data, 'wantsPct'),
    savingsPct: _i(data, 'savingsPct'),
    updatedAt: updatedAtMs,
    syncState: SyncStates.synced,
  );

  static MyAccountRow myAccountFromWire({
    required String id,
    required int updatedAtMs,
    required int? deletedAtMs,
    required Map<String, Object?> data,
  }) => MyAccountRow(
    id: id,
    counterpartyKey: _s(data, 'counterpartyKey'),
    label: _s(data, 'label'),
    updatedAt: updatedAtMs,
    deletedAt: deletedAtMs,
    syncState: SyncStates.synced,
  );

  /// The change id of an override is its counterparty key.
  static CounterpartyOverrideRow counterpartyOverrideFromWire({
    required String id,
    required int updatedAtMs,
    required Map<String, Object?> data,
  }) => CounterpartyOverrideRow(
    counterpartyKey: _sn(data, 'counterpartyKey') ?? id,
    counterpartyClass: _s(data, 'class', 'business'),
    updatedAt: updatedAtMs,
    syncState: SyncStates.synced,
  );

  /// A whole push change for a local row (used by "Keep and merge", which
  /// queues every record again with its own updatedAt).
  static Map<String, Object?> change({
    required SyncEntity entity,
    required String id,
    required int updatedAtMs,
    required bool deleted,
    required Map<String, Object?> data,
  }) => {
    'entity': entity.wireName,
    'op': deleted ? OutboxOp.delete.wireName : OutboxOp.upsert.wireName,
    'id': id,
    'updatedAt': iso(updatedAtMs),
    'data': data,
  };
}
