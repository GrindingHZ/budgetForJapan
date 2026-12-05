import '../../../payments/domain/entities/payment_type.dart';
import '../../domain/entities/ai_reading.dart';
import '../../domain/repositories/ai_reading_repositories.dart';

/// JSON of POST /v1/capture/extract (packages/api-contract/openapi.json:
/// ExtractRequestDto, ExtractResponseDto) ↔ domain (TR-ARC-02).
abstract final class ExtractDto {
  static const requestSchema = 'ExtractRequestDto';
  static const itemSchema = 'ExtractItemDto';
  static const responseSchema = 'ExtractResponseDto';
  static const resultSchema = 'ExtractionDto';

  static const resultFields = {
    'id',
    'isPayment',
    'type',
    'amountSen',
    'currency',
    'counterparty',
    'counterpartyKind',
    'categoryId',
    'confidence',
  };

  /// ADR 0025 result fields; in the contract once openapi.json is
  /// regenerated from the server.
  static const templateResultFields = {'source', 'templateId'};

  static Map<String, Object?> request(List<ExtractItem> items) => {
    'items': [
      for (final i in items)
        {
          'id': i.id,
          'app': i.app,
          if (i.title != null) 'title': i.title,
          'text': i.text,
          if (i.postedAt != null)
            'postedAt': i.postedAt!.toUtc().toIso8601String(),
          if (i.channel != null) 'channel': i.channel,
        },
    ],
  };

  /// `{model, results: [...]}` by id. Results that do not parse are dropped.
  static Map<String, AiReading> response(Object? json) {
    if (json is! Map) return const {};
    final results = json['results'];
    if (results is! List) return const {};
    final out = <String, AiReading>{};
    for (final r in results) {
      if (r is! Map) continue;
      final id = r['id'];
      final reading = _reading(r);
      if (id is String && reading != null) out.putIfAbsent(id, () => reading);
    }
    return out;
  }

  static AiReading? _reading(Map<Object?, Object?> r) {
    final isPayment = r['isPayment'];
    final confidence = r['confidence'];
    if (isPayment is! bool || confidence is! num) return null;
    final type = r['type'];
    final amount = r['amountSen'];
    String? text(Object? v) => v is String && v.isNotEmpty ? v : null;
    return AiReading(
      isPayment: isPayment,
      type: type == 'spent' || type == 'received'
          ? PaymentType.fromWire(type as String)
          : null,
      amountSen: amount is int && amount >= 0 ? amount : null,
      currency: text(r['currency']),
      counterparty: text(r['counterparty']),
      counterpartyKind: AiCounterpartyKind.fromWire(
        text(r['counterpartyKind']),
      ),
      categoryId: text(r['categoryId']),
      confidence: confidence.toDouble().clamp(0, 1),
      templateId: text(r['templateId']),
    );
  }
}
