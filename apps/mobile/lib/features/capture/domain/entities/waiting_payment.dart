import 'package:decimal/decimal.dart';

import '../../../payments/domain/entities/payment_type.dart';
import '../rules/counterparty_class.dart';
import 'ai_reading.dart';
import '../rules/types.dart';

/// A waiting payment: found in a notification, not checked yet (glossary 1.5).
/// Not in any total. Never synced.
class WaitingPayment {
  const WaitingPayment({
    required this.id,
    required this.amount,
    this.currency = 'MYR',
    this.merchant,
    required this.type,
    required this.sourcePackage,
    required this.rawNotificationText,
    required this.postTime,
    this.notificationKey,
    required this.dedupKey,
    required this.format,
    this.categoryId,
    this.likelyPromotion = false,
    required this.createdAt,
    this.edited = false,
    this.directionUnclear = false,
    this.counterpartyKey = '',
    this.counterpartyClass = CounterpartyClass.unknown,
    this.ownTransfer = false,
    this.categoryHint,
    this.note,
    this.notificationTitle,
    this.channel,
    this.aiStatus = AiReadStatus.skipped,
    this.ai,
  });

  final String id;
  final Decimal amount;
  final String currency;

  /// The counterparty name (Shop), cleaned (BR-CAP-07). Null when none was read.
  final String? merchant;
  final PaymentType type;
  final String sourcePackage;
  final String rawNotificationText;

  /// The notification post time, ms since 1970 UTC. Becomes paidAt (BR-CHK-08).
  final int postTime;
  final String? notificationKey;
  final String dedupKey;
  final CaptureFormat format;

  /// The category the user chose on this card (suggestion source 1).
  final String? categoryId;
  final bool likelyPromotion;
  final int createdAt;
  final bool edited;

  /// BR-CAP-06: the user must pick Spent or Received before saving (BR-CHK-04).
  final bool directionUnclear;
  final String counterpartyKey;
  final CounterpartyClass counterpartyClass;
  final bool ownTransfer;

  /// A canonical category id an exact rule suggests (Grab ride → transport).
  final String? categoryHint;
  final String? note;
  final String? notificationTitle;

  /// The notification channel id (ADR 0025).
  final String? channel;
  final AiReadStatus aiStatus;

  /// The AI reading, once it is back (BR-AIX-05).
  final AiReading? ai;

  /// The learned template that read it; saving or dropping votes for it
  /// (ADR 0025).
  String? get templateId => ai?.templateId;

  static const _keep = Object();

  WaitingPayment copyWith({
    Decimal? amount,
    Object? merchant = _keep,
    PaymentType? type,
    int? postTime,
    String? dedupKey,
    Object? categoryId = _keep,
    bool? edited,
    bool? directionUnclear,
    String? counterpartyKey,
    CounterpartyClass? counterpartyClass,
    bool? ownTransfer,
    Object? note = _keep,
    AiReadStatus? aiStatus,
    Object? ai = _keep,
  }) => WaitingPayment(
    id: id,
    amount: amount ?? this.amount,
    currency: currency,
    merchant: identical(merchant, _keep) ? this.merchant : merchant as String?,
    type: type ?? this.type,
    sourcePackage: sourcePackage,
    rawNotificationText: rawNotificationText,
    postTime: postTime ?? this.postTime,
    notificationKey: notificationKey,
    dedupKey: dedupKey ?? this.dedupKey,
    format: format,
    categoryId: identical(categoryId, _keep)
        ? this.categoryId
        : categoryId as String?,
    likelyPromotion: likelyPromotion,
    createdAt: createdAt,
    edited: edited ?? this.edited,
    directionUnclear: directionUnclear ?? this.directionUnclear,
    counterpartyKey: counterpartyKey ?? this.counterpartyKey,
    counterpartyClass: counterpartyClass ?? this.counterpartyClass,
    ownTransfer: ownTransfer ?? this.ownTransfer,
    categoryHint: categoryHint,
    note: identical(note, _keep) ? this.note : note as String?,
    notificationTitle: notificationTitle,
    channel: channel,
    aiStatus: aiStatus ?? this.aiStatus,
    ai: identical(ai, _keep) ? this.ai : ai as AiReading?,
  );

  @override
  bool operator ==(Object other) =>
      other is WaitingPayment &&
      other.id == id &&
      other.amount == amount &&
      other.merchant == merchant &&
      other.type == type &&
      other.postTime == postTime &&
      other.dedupKey == dedupKey &&
      other.categoryId == categoryId &&
      other.edited == edited &&
      other.directionUnclear == directionUnclear &&
      other.counterpartyKey == counterpartyKey &&
      other.counterpartyClass == counterpartyClass &&
      other.ownTransfer == ownTransfer &&
      other.note == note &&
      other.aiStatus == aiStatus &&
      other.ai == ai;

  @override
  int get hashCode => Object.hash(id, amount, merchant, type, categoryId);

  @override
  String toString() => 'WaitingPayment($id, $amount ${type.name}, $merchant)';
}

/// The Koban rule direction as a payment type.
PaymentType paymentTypeOf(TransactionType t) =>
    t == TransactionType.receive ? PaymentType.received : PaymentType.spent;

/// A payment type as the Koban rule direction (dedup keys and rules use it).
TransactionType transactionTypeOf(PaymentType t) => t == PaymentType.received
    ? TransactionType.receive
    : TransactionType.withdraw;
