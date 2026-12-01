import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/repositories.dart';
import '../../../payments/domain/entities/payment_type.dart';
import '../../domain/entities/category.dart';
import '../../domain/repositories/category_repository.dart';
import '../../domain/rules/category_rules.dart';
import '../widgets/category_edit_sheet.dart';

/// The writes of Settings → Categories and buckets (BR-CAT-02…05). Every one
/// goes through the category repository, so through the outbox (TR-SYN-01).
class CategorySettingsController {
  CategorySettingsController(this._repo);

  final CategoryRepository _repo;

  Future<Category> add(CategoryEdit e) => _repo.add(
    NewCategory(
      name: e.name,
      type: e.type,
      bucket: e.bucket,
      countsAsIncome: e.countsAsIncome,
      worksLike: e.worksLike,
    ),
  );

  /// Applies the changes of the sheet to [c]: archive, or rename, bucket,
  /// counts as income and Works like.
  Future<void> apply(Category c, CategoryEdit e) async {
    if (e.archive) return _repo.archive(c.id);
    if (e.name != c.name) await _repo.rename(c.id, e.name);
    if (c.type == PaymentType.spent &&
        e.bucket != null &&
        e.bucket != c.bucket) {
      await _repo.setBucket(c.id, e.bucket!);
    }
    if (c.type == PaymentType.received &&
        e.countsAsIncome != c.countsAsIncome) {
      await _repo.setCountsAsIncome(c.id, e.countsAsIncome);
    }
    if (CategoryRules.canLinkWorksLike(c) && e.worksLike != c.canonicalId) {
      await _repo.setWorksLike(c.id, e.worksLike);
    }
  }

  Future<void> setBucket(Category c, Bucket b) => _repo.setBucket(c.id, b);

  Future<void> setCountsAsIncome(Category c, bool v) =>
      _repo.setCountsAsIncome(c.id, v);

  Future<void> restore(Category c) => _repo.restore(c.id);
}

final categorySettingsControllerProvider = Provider<CategorySettingsController>(
  (ref) => CategorySettingsController(ref.watch(categoryRepositoryProvider)),
);
