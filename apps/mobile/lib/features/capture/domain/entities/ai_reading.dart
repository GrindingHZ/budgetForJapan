import '../../../payments/domain/entities/payment_type.dart';

/// Where a waiting payment is in the AI reading (BR-AIX-01). [pending]: to
/// send; [failed]: the last try failed, tried again later; [skipped]: never
/// sent (captured signed out, or before AI reading existed).
enum AiReadStatus {
  pending,
  done,
  failed,
  skipped;

  String get wireName => name;

  static AiReadStatus fromWire(String value) =>
      values.firstWhere((e) => e.name == value, orElse: () => skipped);
}

/// Who the other side is, as the AI read it.
enum AiCounterpartyKind {
  business('business'),
  person('person'),
  ownAccount('own_account'),
  unknown('unknown');

  const AiCounterpartyKind(this.wireName);

  final String wireName;

  static AiCounterpartyKind fromWire(String? value) =>
      values.firstWhere((e) => e.wireName == value, orElse: () => unknown);
}

/// The AI reading of one notification (POST /v1/capture/extract, BR-AIX-03).
class AiReading {
  const AiReading({
    required this.isPayment,
    this.type,
    this.amountSen,
    this.currency,
    this.counterparty,
    this.counterpartyKind = AiCounterpartyKind.unknown,
    this.categoryId,
    required this.confidence,
    this.templateId,
  });

  final bool isPayment;
  final PaymentType? type;

  /// The amount in sen (RM 12.30 → 1230).
  final int? amountSen;
  final String? currency;
  final String? counterparty;
  final AiCounterpartyKind counterpartyKind;

  /// A default (canonical) category id of [type].
  final String? categoryId;

  /// 0…1: how sure the whole reading is.
  final double confidence;

  /// The learned template that read it (ADR 0025); null when none.
  final String? templateId;

  @override
  bool operator ==(Object other) =>
      other is AiReading &&
      other.isPayment == isPayment &&
      other.type == type &&
      other.amountSen == amountSen &&
      other.currency == currency &&
      other.counterparty == counterparty &&
      other.counterpartyKind == counterpartyKind &&
      other.categoryId == categoryId &&
      other.confidence == confidence &&
      other.templateId == templateId;

  @override
  int get hashCode => Object.hash(
    isPayment,
    type,
    amountSen,
    currency,
    counterparty,
    counterpartyKind,
    categoryId,
    confidence,
    templateId,
  );

  @override
  String toString() =>
      'AiReading(${type?.name}, $amountSen, $counterparty, '
      '${counterpartyKind.wireName}, $categoryId, $confidence)';
}
