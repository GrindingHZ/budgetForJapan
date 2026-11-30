import '../../../payments/domain/entities/payment_type.dart';
import '../../domain/entities/suggestion_inputs.dart';

/// JSON of POST /v1/suggestions/lookup (packages/api-contract/openapi.json:
/// LookupRequestDto, LookupResponseDto) ↔ domain (TR-ARC-02).
abstract final class LookupDto {
  /// `{items: [{key, type}]}`. Only the key and the type: nothing else about
  /// the payment leaves the phone (BR-AIG-02, BR-KEY-03).
  static Map<String, Object?> request(List<LookupItem> items) => {
    'items': [
      for (final i in items) {'key': i.key, 'type': i.type.wireName},
    ],
  };

  /// `{results: [{key, type, crowd, ai}]}`. Results that do not parse are dropped.
  static List<LookupAnswer> response(Object? json) {
    if (json is! Map) return const [];
    final results = json['results'];
    if (results is! List) return const [];
    return [
      for (final r in results)
        if (_answer(r) case final LookupAnswer a) a,
    ];
  }

  static LookupAnswer? _answer(Object? r) {
    if (r is! Map) return null;
    final key = r['key'];
    final type = r['type'];
    if (key is! String || (type != 'spent' && type != 'received')) return null;
    return LookupAnswer(
      key: key,
      type: PaymentType.fromWire(type as String),
      crowd: crowdFromJson(r['crowd']),
      ai: aiFromJson(r['ai']),
    );
  }

  static CrowdResult? crowdFromJson(Object? c) {
    if (c is! Map) return null;
    final voters = c['voters'];
    final picked = c['pickedCanonicalId'];
    final chips = c['chips'];
    return CrowdResult(
      pickedCanonicalId: picked is String ? picked : null,
      voters: voters is num ? voters.toInt() : 0,
      chips: [
        if (chips is List)
          for (final chip in chips)
            if (chip is Map &&
                chip['canonicalId'] is String &&
                chip['share'] is num)
              CrowdChip(
                canonicalId: chip['canonicalId'] as String,
                share: (chip['share'] as num).toDouble(),
              ),
      ],
    );
  }

  static Map<String, Object?> crowdToJson(CrowdResult c) => {
    'pickedCanonicalId': c.pickedCanonicalId,
    'voters': c.voters,
    'chips': [
      for (final chip in c.chips)
        {'canonicalId': chip.canonicalId, 'share': chip.share},
    ],
  };

  static AiGuess? aiFromJson(Object? a) {
    if (a is! Map) return null;
    final id = a['canonicalId'];
    final confidence = a['confidence'];
    if (id is! String || confidence is! num) return null;
    return AiGuess(canonicalId: id, confidence: confidence.toDouble());
  }
}
