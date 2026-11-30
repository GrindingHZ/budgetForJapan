import '../../../payments/domain/entities/payment_type.dart';
import '../entities/category.dart';

/// The categories. Writes go through the outbox (TR-SYN-01).
abstract interface class CategoryRepository {
  /// All categories that are not deleted, in display order. Archived ones included.
  Stream<List<Category>> watchAll();

  Future<List<Category>> all();

  Future<Category?> byId(String id);

  /// Categories of [type] that can be picked for a new payment (not archived) (BR-CAT-01, BR-CAT-05).
  Future<List<Category>> pickable(PaymentType type);
}
