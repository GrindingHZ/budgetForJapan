import '../../../payments/domain/entities/payment_type.dart';

/// One row of the memory query (TR-SUG-02): a category, how many saved
/// payments of the counterparty and type have it, and the newest paidAt.
class MemoryRow {
  const MemoryRow({
    required this.categoryId,
    required this.count,
    required this.lastAt,
  });

  final String categoryId;
  final int count;

  /// ms since 1970 UTC.
  final int lastAt;

  @override
  bool operator ==(Object other) =>
      other is MemoryRow &&
      other.categoryId == categoryId &&
      other.count == count &&
      other.lastAt == lastAt;

  @override
  int get hashCode => Object.hash(categoryId, count, lastAt);

  @override
  String toString() => 'MemoryRow($categoryId, $count, $lastAt)';
}

/// One crowd chip: a canonical category and its share of the votes.
class CrowdChip {
  const CrowdChip({required this.canonicalId, required this.share});

  final String canonicalId;

  /// votes ÷ voters, 0…1.
  final double share;

  @override
  bool operator ==(Object other) =>
      other is CrowdChip &&
      other.canonicalId == canonicalId &&
      other.share == share;

  @override
  int get hashCode => Object.hash(canonicalId, share);
}

/// The crowd directory entry of one business key and type (BR-CRD-02).
class CrowdResult {
  const CrowdResult({
    this.pickedCanonicalId,
    required this.voters,
    this.chips = const [],
  });

  /// Set by the server with ≥ 5 voters and a top share ≥ 70%.
  final String? pickedCanonicalId;
  final int voters;

  /// Categories with share ≥ 30%, highest first.
  final List<CrowdChip> chips;

  @override
  bool operator ==(Object other) =>
      other is CrowdResult &&
      other.pickedCanonicalId == pickedCanonicalId &&
      other.voters == voters &&
      _listEq(other.chips, chips);

  @override
  int get hashCode =>
      Object.hash(pickedCanonicalId, voters, Object.hashAll(chips));
}

/// The AI guess of one business key and type (BR-AIG-03).
class AiGuess {
  const AiGuess({required this.canonicalId, required this.confidence});

  final String canonicalId;

  /// 0…1.
  final double confidence;

  @override
  bool operator ==(Object other) =>
      other is AiGuess &&
      other.canonicalId == canonicalId &&
      other.confidence == confidence;

  @override
  int get hashCode => Object.hash(canonicalId, confidence);
}

/// What the server said about one key and type (TR-SUG-03), as cached.
class LookupAnswer {
  const LookupAnswer({
    required this.key,
    required this.type,
    this.crowd,
    this.ai,
  });

  final String key;
  final PaymentType type;
  final CrowdResult? crowd;
  final AiGuess? ai;

  @override
  bool operator ==(Object other) =>
      other is LookupAnswer &&
      other.key == key &&
      other.type == type &&
      other.crowd == crowd &&
      other.ai == ai;

  @override
  int get hashCode => Object.hash(key, type, crowd, ai);
}

/// One item of a lookup request: a business counterparty key and a type.
class LookupItem {
  const LookupItem(this.key, this.type);

  final String key;
  final PaymentType type;

  @override
  bool operator ==(Object other) =>
      other is LookupItem && other.key == key && other.type == type;

  @override
  int get hashCode => Object.hash(key, type);

  @override
  String toString() => 'LookupItem($key, ${type.name})';
}

bool _listEq<T>(List<T> a, List<T> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
