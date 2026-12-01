import 'package:bolui/core/database/default_categories.dart';
import 'package:bolui/features/categories/domain/entities/category.dart';
import 'package:bolui/features/payments/domain/entities/payment_type.dart';

/// The default categories of spec 5.1 as domain entities.
List<Category> defaultCategoryEntities() => [
  for (final (i, d) in defaultCategories.indexed)
    Category(
      id: d.id,
      name: d.name,
      type: PaymentType.fromWire(d.type),
      bucket: Bucket.fromWire(d.bucket),
      countsAsIncome: d.countsAsIncome,
      canonicalId: d.id,
      colorHex: d.colorHex,
      isDefault: true,
      sortOrder: i,
    ),
];

/// [base] with the category [id] replaced by [change] of it.
List<Category> withCategory(
  List<Category> base,
  String id,
  Category Function(Category c) change,
) => [for (final c in base) c.id == id ? change(c) : c];

/// A copy of [c] with some fields changed.
Category copyCategory(
  Category c, {
  String? name,
  Bucket? bucket,
  bool? archived,
  bool? countsAsIncome,
}) => Category(
  id: c.id,
  name: name ?? c.name,
  type: c.type,
  bucket: bucket ?? c.bucket,
  countsAsIncome: countsAsIncome ?? c.countsAsIncome,
  canonicalId: c.canonicalId,
  colorHex: c.colorHex,
  isDefault: c.isDefault,
  archived: archived ?? c.archived,
  sortOrder: c.sortOrder,
);

/// A custom category.
Category customCategory(
  String id,
  String name, {
  PaymentType type = PaymentType.spent,
  Bucket? bucket = Bucket.wants,
  String? canonicalId,
  bool archived = false,
}) => Category(
  id: id,
  name: name,
  type: type,
  bucket: type == PaymentType.spent ? bucket : null,
  canonicalId: canonicalId,
  colorHex: '#3949AB',
  archived: archived,
  sortOrder: 100,
);
