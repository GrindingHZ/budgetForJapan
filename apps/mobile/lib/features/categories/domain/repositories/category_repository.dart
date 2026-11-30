import '../../../payments/domain/entities/payment_type.dart';
import '../entities/category.dart';
import '../rules/category_rules.dart';

/// The categories. Writes go through the outbox (TR-SYN-01).
abstract interface class CategoryRepository {
  /// All categories that are not deleted, in display order. Archived ones included.
  Stream<List<Category>> watchAll();

  Future<List<Category>> all();

  Future<Category?> byId(String id);

  /// Categories of [type] that can be picked for a new payment (not archived) (BR-CAT-01, BR-CAT-05).
  Future<List<Category>> pickable(PaymentType type);

  /// BR-CAT-04: adds a custom category. Throws a ValidationFailure when the
  /// name breaks BR-CAT-04 or "Works like…" is not a default of the same type.
  Future<Category> add(NewCategory input);

  /// BR-CAT-05: any category can be renamed (1–30 chars, unique per type).
  Future<void> rename(String id, String name);

  /// BR-CAT-02: moves a Spent category to [bucket]. It applies to all months,
  /// because the bucket belongs to the category.
  Future<void> setBucket(String id, Bucket bucket);

  /// BR-CAT-03: Counts as income of a Received category.
  Future<void> setCountsAsIncome(String id, bool value);

  /// BR-CAT-04: "Works like…" of a custom category ([canonicalId] null = personal).
  Future<void> setWorksLike(String id, String? canonicalId);

  /// BR-CAT-05: archives a custom category. Defaults cannot be archived or deleted.
  Future<void> archive(String id);

  /// Brings an archived custom category back.
  Future<void> restore(String id);
}
