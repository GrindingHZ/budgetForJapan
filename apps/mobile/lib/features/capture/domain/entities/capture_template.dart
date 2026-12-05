import '../../../payments/domain/entities/payment_type.dart';
import 'ai_reading.dart';

/// A trusted learned template (ADR 0025): the title and text skeletons of one
/// app's notification wording and what they mean.
class CaptureTemplate {
  const CaptureTemplate({
    required this.id,
    required this.app,
    required this.title,
    required this.body,
    required this.isPayment,
    this.type,
    this.counterpartyKind = AiCounterpartyKind.unknown,
    this.categoryId,
    this.amountIndex,
    this.updatedAt = 0,
  });

  final String id;
  final String app;

  /// Skeletons (see rules/skeleton.dart).
  final String title;
  final String body;
  final bool isPayment;
  final PaymentType? type;
  final AiCounterpartyKind counterpartyKind;
  final String? categoryId;

  /// Which {AMT} is the payment: amounts of the text first, then of the title.
  final int? amountIndex;

  /// ms since 1970 UTC.
  final int updatedAt;

  @override
  bool operator ==(Object other) =>
      other is CaptureTemplate &&
      other.id == id &&
      other.app == app &&
      other.title == title &&
      other.body == body &&
      other.isPayment == isPayment &&
      other.type == type &&
      other.counterpartyKind == counterpartyKind &&
      other.categoryId == categoryId &&
      other.amountIndex == amountIndex &&
      other.updatedAt == updatedAt;

  @override
  int get hashCode => Object.hash(id, app, title, body, isPayment, updatedAt);

  @override
  String toString() => 'CaptureTemplate($id, $app, $isPayment)';
}

/// One answer of GET /v1/capture/templates: trusted templates to keep,
/// rejected ids to remove, the full promotion channel set and the cursor.
class TemplateUpdate {
  const TemplateUpdate({
    this.serverTime,
    this.trusted = const [],
    this.rejected = const {},
    this.promoChannels = const {},
  });

  /// The next `since`; null keeps the current one.
  final String? serverTime;
  final List<CaptureTemplate> trusted;
  final Set<String> rejected;
  final Set<({String app, String channel})> promoChannels;
}

/// A queued vote for POST /v1/capture/feedback: the user saved the card
/// (true) or swiped "Not a payment" (false).
class TemplateVote {
  const TemplateVote({
    required this.templateId,
    required this.isPayment,
    this.createdAt = 0,
  });

  final String templateId;
  final bool isPayment;
  final int createdAt;

  @override
  bool operator ==(Object other) =>
      other is TemplateVote &&
      other.templateId == templateId &&
      other.isPayment == isPayment &&
      other.createdAt == createdAt;

  @override
  int get hashCode => Object.hash(templateId, isPayment, createdAt);

  @override
  String toString() => 'TemplateVote($templateId, $isPayment)';
}
