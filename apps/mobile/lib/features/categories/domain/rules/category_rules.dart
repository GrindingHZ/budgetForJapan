import '../../../../core/config/constants.dart';
import '../../../payments/domain/entities/payment_type.dart';
import '../entities/category.dart';

/// Why a category name cannot be used (BR-CAT-04).
enum CategoryNameError { empty, tooLong, taken }

/// What the user typed for a new category (BR-CAT-04).
class NewCategory {
  const NewCategory({
    required this.name,
    required this.type,
    this.bucket,
    this.countsAsIncome = false,
    this.worksLike,
  });

  final String name;
  final PaymentType type;

  /// Spent only (BR-CAT-02).
  final Bucket? bucket;

  /// Received only (BR-CAT-03).
  final bool countsAsIncome;

  /// The canonical id of one default category of the same type (BR-CAT-04).
  final String? worksLike;
}

/// The category rules BR-CAT-01…05. Pure.
abstract final class CategoryRules {
  /// The name as it is stored: trimmed, inner spaces collapsed.
  static String cleanName(String raw) =>
      raw.trim().replaceAll(RegExp(r'\s+'), ' ');

  /// BR-CAT-04: 1–30 characters, unique per type ignoring case. [existing] is
  /// every category that is not deleted (archived ones included, so an archived
  /// name is not taken twice). [excludeId] is the category being renamed.
  static CategoryNameError? validateName(
    String raw, {
    required PaymentType type,
    required Iterable<Category> existing,
    String? excludeId,
  }) {
    final name = cleanName(raw);
    if (name.isEmpty) return CategoryNameError.empty;
    if (name.length > AppConstants.categoryNameMax) {
      return CategoryNameError.tooLong;
    }
    final lower = name.toLowerCase();
    for (final c in existing) {
      if (c.id == excludeId || c.type != type) continue;
      if (c.name.toLowerCase() == lower) return CategoryNameError.taken;
    }
    return null;
  }

  /// BR-CAT-02: every Spent category is in exactly one bucket; a Received one in none.
  static Bucket? bucketFor(PaymentType type, Bucket? wanted) =>
      type == PaymentType.spent ? (wanted ?? Bucket.wants) : null;

  /// BR-CAT-03: only Received categories count as income.
  static bool countsAsIncomeFor(PaymentType type, bool wanted) =>
      type == PaymentType.received && wanted;

  /// BR-CAT-02: any Spent category can move to another bucket.
  static bool canMoveBucket(Category c) => c.type == PaymentType.spent;

  /// BR-CAT-03: any Received category can switch Counts as income.
  static bool canToggleIncome(Category c) => c.type == PaymentType.received;

  /// BR-CAT-05: any category can be renamed.
  static bool canRename(Category c) => true;

  /// BR-CAT-05: only a custom category can be archived; defaults are never
  /// deleted or archived, only renamed.
  static bool canArchive(Category c) => !c.isDefault && !c.archived;

  static bool canRestore(Category c) => !c.isDefault && c.archived;

  /// BR-CAT-04: "Works like…" is set on custom categories only; defaults are
  /// their own canonical id.
  static bool canLinkWorksLike(Category c) => !c.isDefault;

  /// BR-CAT-04: the default categories of [type] a custom one can work like.
  static List<Category> worksLikeOptions(
    PaymentType type,
    Iterable<Category> categories,
  ) => [
    for (final c in categories)
      if (c.isDefault && c.type == type && c.canonicalId != null) c,
  ];

  /// True when [canonicalId] is a default category of [type] (BR-CAT-04, BR-AIG-03).
  static bool isDefaultCanonical(
    String? canonicalId,
    PaymentType type,
    Iterable<Category> categories,
  ) =>
      canonicalId != null &&
      categories.any(
        (c) => c.isDefault && c.type == type && c.canonicalId == canonicalId,
      );

  /// BR-CAT-01 / BR-CAT-05: the categories a new payment of [type] can get.
  static bool isPickable(Category c, PaymentType type) =>
      c.type == type && !c.archived;
}
