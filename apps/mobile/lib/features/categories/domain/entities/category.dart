import '../../../payments/domain/entities/payment_type.dart';

/// Needs, Wants or Savings (BR-CAT-02).
enum Bucket {
  needs,
  wants,
  savings;

  String get wireName => name;

  static Bucket? fromWire(String? v) =>
      v == null ? null : values.firstWhere((e) => e.name == v);
}

/// A category (spec 5.1). For Spent or for Received, never both (BR-CAT-01).
class Category {
  const Category({
    required this.id,
    required this.name,
    required this.type,
    this.bucket,
    this.countsAsIncome = false,
    this.canonicalId,
    required this.colorHex,
    this.isDefault = false,
    this.archived = false,
    this.sortOrder = 0,
  });

  /// The id of a default category is its canonical slug, for example `food`.
  final String id;
  final String name;
  final PaymentType type;
  final Bucket? bucket;
  final bool countsAsIncome;
  final String? canonicalId;
  final String colorHex;
  final bool isDefault;
  final bool archived;
  final int sortOrder;

  /// The colour as an ARGB int, for example 0xFFE5483B.
  int get colorValue =>
      0xFF000000 | int.parse(colorHex.replaceFirst('#', ''), radix: 16);

  @override
  bool operator ==(Object other) =>
      other is Category &&
      other.id == id &&
      other.name == name &&
      other.type == type &&
      other.bucket == bucket &&
      other.countsAsIncome == countsAsIncome &&
      other.canonicalId == canonicalId &&
      other.isDefault == isDefault &&
      other.archived == archived &&
      other.sortOrder == sortOrder &&
      other.colorHex == colorHex;

  @override
  int get hashCode => Object.hash(
    id,
    name,
    type,
    bucket,
    countsAsIncome,
    canonicalId,
    archived,
    sortOrder,
  );

  @override
  String toString() => 'Category($id, $name)';
}

/// Shown for a payment with no category (BR-CHK-04). Not a stored category.
abstract final class Uncategorized {
  static const colorHex = '#9E9E9E';
}
