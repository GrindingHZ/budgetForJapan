import '../../../../core/database/app_database.dart';
import '../../../../core/database/outbox_writer.dart';
import '../../../payments/domain/entities/payment_type.dart';
import '../../domain/entities/category.dart';
import '../../domain/repositories/category_repository.dart';

/// Drift row → domain (TR-ARC-02).
Category categoryFromRow(CategoryRow r) => Category(
  id: r.id,
  name: r.name,
  type: PaymentType.fromWire(r.type),
  bucket: Bucket.fromWire(r.bucket),
  countsAsIncome: r.countsAsIncome,
  canonicalId: r.canonicalId,
  colorHex: r.colorHex,
  isDefault: r.isDefault,
  archived: r.archived,
  sortOrder: r.sortOrder,
);

/// The categories on drift. Seeded by the database (spec 5.1). The writes of
/// the category settings (another agent) go through [OutboxWriter.saveCategory].
class CategoryRepositoryImpl implements CategoryRepository {
  CategoryRepositoryImpl(this._db, this.outbox);

  final AppDatabase _db;

  /// For the category settings screen (rename, bucket, archive): TR-SYN-01.
  final OutboxWriter outbox;

  @override
  Stream<List<Category>> watchAll() => _db.allCategories().watch().map(
    (rows) => [for (final r in rows) categoryFromRow(r)],
  );

  @override
  Future<List<Category>> all() async => [
    for (final r in await _db.allCategories().get()) categoryFromRow(r),
  ];

  @override
  Future<Category?> byId(String id) async {
    final r = await _db.categoryById(id).getSingleOrNull();
    return r == null || r.deletedAt != null ? null : categoryFromRow(r);
  }

  @override
  Future<List<Category>> pickable(PaymentType type) async => [
    for (final c in await all())
      if (c.type == type && !c.archived) c,
  ];
}
