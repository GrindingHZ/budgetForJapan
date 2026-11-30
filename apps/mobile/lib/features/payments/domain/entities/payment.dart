import 'package:decimal/decimal.dart';

import '../../../capture/domain/rules/counterparty_class.dart';
import '../../../capture/domain/rules/types.dart' show CaptureFormat;
import 'payment_type.dart';

/// A saved payment (glossary 1.5). It counts in totals and syncs.
class Payment {
  const Payment({
    required this.id,
    required this.amount,
    this.currency = 'MYR',
    required this.type,
    this.ownTransfer = false,
    required this.counterpartyName,
    required this.counterpartyKey,
    this.counterpartyClass = CounterpartyClass.unknown,
    this.categoryId,
    this.note,
    required this.paidAt,
    required this.source,
    this.sourcePackage,
    this.rawNotificationText,
    this.notificationKey,
    required this.dedupKey,
    this.captureFormat = CaptureFormat.known,
    this.edited = false,
    this.hiddenFromLeaderboards = false,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    this.synced = false,
  });

  final String id;
  final Decimal amount;
  final String currency;
  final PaymentType type;
  final bool ownTransfer;

  /// Shown as Shop. Empty when nothing was read or typed.
  final String counterpartyName;

  /// BR-KEY-01.
  final String counterpartyKey;
  final CounterpartyClass counterpartyClass;
  final String? categoryId;
  final String? note;

  /// ms since 1970 UTC. The notification post time for a captured payment (BR-CHK-08).
  final int paidAt;
  final PaymentSource source;
  final String? sourcePackage;
  final String? rawNotificationText;
  final String? notificationKey;
  final String dedupKey;
  final CaptureFormat captureFormat;
  final bool edited;
  final bool hiddenFromLeaderboards;
  final int createdAt;
  final int updatedAt;
  final int? deletedAt;

  /// True when the server has this version (syncState synced).
  final bool synced;

  bool get isDeleted => deletedAt != null;

  static const _keep = Object();

  Payment copyWith({
    Decimal? amount,
    PaymentType? type,
    bool? ownTransfer,
    String? counterpartyName,
    String? counterpartyKey,
    CounterpartyClass? counterpartyClass,
    Object? categoryId = _keep,
    Object? note = _keep,
    int? paidAt,
    bool? edited,
    bool? hiddenFromLeaderboards,
    Object? deletedAt = _keep,
  }) => Payment(
    id: id,
    amount: amount ?? this.amount,
    currency: currency,
    type: type ?? this.type,
    ownTransfer: ownTransfer ?? this.ownTransfer,
    counterpartyName: counterpartyName ?? this.counterpartyName,
    counterpartyKey: counterpartyKey ?? this.counterpartyKey,
    counterpartyClass: counterpartyClass ?? this.counterpartyClass,
    categoryId: identical(categoryId, _keep)
        ? this.categoryId
        : categoryId as String?,
    note: identical(note, _keep) ? this.note : note as String?,
    paidAt: paidAt ?? this.paidAt,
    source: source,
    sourcePackage: sourcePackage,
    rawNotificationText: rawNotificationText,
    notificationKey: notificationKey,
    dedupKey: dedupKey,
    captureFormat: captureFormat,
    edited: edited ?? this.edited,
    hiddenFromLeaderboards:
        hiddenFromLeaderboards ?? this.hiddenFromLeaderboards,
    createdAt: createdAt,
    updatedAt: updatedAt,
    deletedAt: identical(deletedAt, _keep) ? this.deletedAt : deletedAt as int?,
    synced: synced,
  );

  @override
  bool operator ==(Object other) =>
      other is Payment &&
      other.id == id &&
      other.amount == amount &&
      other.type == type &&
      other.ownTransfer == ownTransfer &&
      other.counterpartyName == counterpartyName &&
      other.counterpartyKey == counterpartyKey &&
      other.counterpartyClass == counterpartyClass &&
      other.categoryId == categoryId &&
      other.note == note &&
      other.paidAt == paidAt &&
      other.edited == edited &&
      other.hiddenFromLeaderboards == hiddenFromLeaderboards &&
      other.updatedAt == updatedAt &&
      other.deletedAt == deletedAt;

  @override
  int get hashCode => Object.hash(id, amount, type, categoryId, updatedAt);

  @override
  String toString() =>
      'Payment($id, $amount ${type.name}, $counterpartyName, $categoryId)';
}

/// The fields of a payment the user types in (BR-CHK-08).
class ManualPaymentInput {
  const ManualPaymentInput({
    required this.amount,
    required this.type,
    this.counterpartyName,
    this.categoryId,
    required this.paidAt,
    this.note,
    this.ownTransfer = false,
  });

  final Decimal amount;
  final PaymentType type;
  final String? counterpartyName;
  final String? categoryId;
  final int paidAt;
  final String? note;
  final bool ownTransfer;
}
