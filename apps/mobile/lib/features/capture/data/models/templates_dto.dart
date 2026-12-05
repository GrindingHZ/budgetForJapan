import '../../../payments/domain/entities/payment_type.dart';
import '../../domain/entities/ai_reading.dart';
import '../../domain/entities/capture_template.dart';

/// JSON of GET /v1/capture/templates and POST /v1/capture/feedback
/// (ADR 0025) ↔ domain (TR-ARC-02). Schema names follow the server; the
/// contract test checks them once openapi.json has them.
abstract final class TemplatesDto {
  static const responseSchema = 'CaptureTemplatesResponseDto';
  static const templateSchema = 'CaptureTemplateDto';
  static const promoChannelSchema = 'PromoChannelDto';
  static const feedbackSchema = 'FeedbackRequestDto';
  static const feedbackItemSchema = 'FeedbackItemDto';

  static const responseFields = {'serverTime', 'templates', 'promoChannels'};
  static const templateFields = {
    'id',
    'app',
    'title',
    'body',
    'status',
    'isPayment',
    'type',
    'counterpartyKind',
    'categoryId',
    'amountIndex',
    'updatedAt',
  };

  /// Upsert trusted, remove rejected. A template that does not parse is
  /// left out; the promotion channels are the full set.
  static TemplateUpdate response(Object? json) {
    if (json is! Map) throw const FormatException('templates');
    final trusted = <CaptureTemplate>[];
    final rejected = <String>{};
    for (final t in json['templates'] as List? ?? const []) {
      if (t is! Map || t['id'] is! String) continue;
      final id = t['id'] as String;
      switch (t['status']) {
        case 'rejected':
          rejected.add(id);
        case 'trusted':
          final template = _template(id, t);
          if (template != null) trusted.add(template);
      }
    }
    final serverTime = json['serverTime'];
    return TemplateUpdate(
      serverTime: serverTime is String && serverTime.isNotEmpty
          ? serverTime
          : null,
      trusted: trusted,
      rejected: rejected,
      promoChannels: {
        for (final c in json['promoChannels'] as List? ?? const [])
          if (c is Map && c['app'] is String && c['channel'] is String)
            (app: c['app'] as String, channel: c['channel'] as String),
      },
    );
  }

  static CaptureTemplate? _template(String id, Map<Object?, Object?> t) {
    final app = t['app'];
    final title = t['title'];
    final body = t['body'];
    final isPayment = t['isPayment'];
    if (app is! String || title is! String || body is! String) return null;
    if (isPayment is! bool) return null;
    final type = t['type'];
    final index = t['amountIndex'];
    final category = t['categoryId'];
    final updated = t['updatedAt'];
    final kind = t['counterpartyKind'];
    return CaptureTemplate(
      id: id,
      app: app,
      title: title,
      body: body,
      isPayment: isPayment,
      type: type == 'spent' || type == 'received'
          ? PaymentType.fromWire(type as String)
          : null,
      counterpartyKind: AiCounterpartyKind.fromWire(
        kind is String ? kind : null,
      ),
      categoryId: category is String && category.isNotEmpty ? category : null,
      amountIndex: index is int && index >= 0 ? index : null,
      updatedAt: updated is String
          ? DateTime.tryParse(updated)?.millisecondsSinceEpoch ?? 0
          : 0,
    );
  }

  static Map<String, Object?> feedback(List<TemplateVote> votes) => {
    'items': [
      for (final v in votes)
        {'templateId': v.templateId, 'isPayment': v.isPayment},
    ],
  };
}
