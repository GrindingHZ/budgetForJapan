import 'package:drift/drift.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/outbox_writer.dart';
import '../../../../core/database/sync_entities.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/utils/ids.dart';
import '../../../payments/domain/entities/payment_type.dart';
import '../../domain/entities/category.dart';
import '../../domain/repositories/category_repository.dart';
import '../../domain/rules/category_rules.dart';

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

/// Colours for custom categories without "Works like…" (ui-direction.md tones).
const customCategoryColors = <String>[
  '#3949AB',
  '#00838F',
  '#C2185B',
  '#6D4C41',
  '#558B2F',
  '#F4511E',
  '#5E35B1',
  '#00897B',
];

/// The categories on drift. Seeded by the database (spec 5.1). Every write goes
/// through [OutboxWriter.saveCategory] (TR-SYN-01).
class CategoryRepositoryImpl implements CategoryRepository {
  CategoryRepositoryImpl(this._db, this.outbox, {IdGenerator? ids})
    : _ids = ids ?? const UuidV7Generator();

  final AppDatabase _db;
  final OutboxWriter outbox;
  final IdGenerator _ids;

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
      if (CategoryRules.isPickable(c, type)) c,
  ];

  Future<CategoryRow> _row(String id) async {
    final r = await _db.categoryById(id).getSingleOrNull();
    if (r == null || r.deletedAt != null) {
      throw NotFoundFailure('category $id');
    }
    return r;
  }

  void _checkName(
    String name,
    PaymentType type,
    List<Category> existing, {
    String? excludeId,
  }) {
    final error = CategoryRules.validateName(
      name,
      type: type,
      existing: existing,
      excludeId: excludeId,
    );
    if (error != null) throw ValidationFailure('name: ${error.name}');
  }

  @override
  Future<Category> add(NewCategory input) => _db.transaction(() async {
    final existing = await all();
    _checkName(input.name, input.type, existing);
    final worksLike = input.worksLike;
    Category? linked;
    if (worksLike != null) {
      if (!CategoryRules.isDefaultCanonical(worksLike, input.type, existing)) {
        throw const ValidationFailure('worksLike');
      }
      linked = existing.firstWhere(
        (c) => c.isDefault && c.canonicalId == worksLike,
      );
    }
    final customCount = existing.where((c) => !c.isDefault).length;
    final maxOrder = existing.fold<int>(
      0,
      (m, c) => c.sortOrder > m ? c.sortOrder : m,
    );
    final row = await outbox.saveCategory(
      CategoryRow(
        id: _ids.newId(),
        name: CategoryRules.cleanName(input.name),
        type: input.type.wireName,
        bucket: CategoryRules.bucketFor(input.type, input.bucket)?.wireName,
        countsAsIncome: CategoryRules.countsAsIncomeFor(
          input.type,
          input.countsAsIncome,
        ),
        canonicalId: worksLike,
        colorHex:
            linked?.colorHex ??
            customCategoryColors[customCount % customCategoryColors.length],
        isDefault: false,
        archived: false,
        sortOrder: maxOrder + 1,
        updatedAt: 0,
        syncState: SyncStates.dirty,
      ),
    );
    return categoryFromRow(row);
  });

  @override
  Future<void> rename(String id, String name) => _db.transaction(() async {
    final row = await _row(id);
    final type = PaymentType.fromWire(row.type);
    _checkName(name, type, await all(), excludeId: id);
    final cleaned = CategoryRules.cleanName(name);
    if (cleaned == row.name) return;
    await outbox.saveCategory(row.copyWith(name: cleaned));
  });

  @override
  Future<void> setBucket(String id, Bucket bucket) => _db.transaction(() async {
    final row = await _row(id);
    if (!CategoryRules.canMoveBucket(categoryFromRow(row))) {
      throw const ValidationFailure('bucket: not a Spent category');
    }
    if (row.bucket == bucket.wireName) return;
    await outbox.saveCategory(row.copyWith(bucket: Value(bucket.wireName)));
  });

  @override
  Future<void> setCountsAsIncome(String id, bool value) =>
      _db.transaction(() async {
        final row = await _row(id);
        if (!CategoryRules.canToggleIncome(categoryFromRow(row))) {
          throw const ValidationFailure('countsAsIncome: not a Received one');
        }
        if (row.countsAsIncome == value) return;
        await outbox.saveCategory(row.copyWith(countsAsIncome: value));
      });

  @override
  Future<void> setWorksLike(String id, String? canonicalId) => _db.transaction(
    () async {
      final row = await _row(id);
      final category = categoryFromRow(row);
      if (!CategoryRules.canLinkWorksLike(category)) {
        throw const ValidationFailure('worksLike: a default category');
      }
      if (canonicalId != null &&
          !CategoryRules.isDefaultCanonical(
            canonicalId,
            category.type,
            await all(),
          )) {
        throw const ValidationFailure('worksLike');
      }
      if (row.canonicalId == canonicalId) return;
      await outbox.saveCategory(row.copyWith(canonicalId: Value(canonicalId)));
    },
  );

  @override
  Future<void> archive(String id) => _db.transaction(() async {
    final row = await _row(id);
    if (!CategoryRules.canArchive(categoryFromRow(row))) {
      throw const ValidationFailure('archive: a default category');
    }
    await outbox.saveCategory(row.copyWith(archived: true));
  });

  @override
  Future<void> restore(String id) => _db.transaction(() async {
    final row = await _row(id);
    if (!CategoryRules.canRestore(categoryFromRow(row))) return;
    await outbox.saveCategory(row.copyWith(archived: false));
  });
}
