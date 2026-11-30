import 'package:decimal/decimal.dart';

import '../entities/payment.dart';
import '../entities/payment_type.dart';

/// The Activity filter (spec 10.1): search text and one category.
class PaymentFilter {
  const PaymentFilter({
    this.query = '',
    this.categoryId,
    this.uncategorized = false,
  });

  final String query;

  /// Only this category. Null with [uncategorized] false means every category.
  final String? categoryId;

  /// Only payments with no category.
  final bool uncategorized;

  bool get isEmpty =>
      query.trim().isEmpty && categoryId == null && !uncategorized;
}

/// The payments that [filter] lets through. Search looks in the shop name and
/// the note, ignoring case. Pure.
List<Payment> filterPayments(List<Payment> payments, PaymentFilter filter) {
  final q = filter.query.trim().toLowerCase();
  return [
    for (final p in payments)
      if ((q.isEmpty ||
              p.counterpartyName.toLowerCase().contains(q) ||
              (p.note ?? '').toLowerCase().contains(q)) &&
          (filter.uncategorized
              ? p.categoryId == null
              : filter.categoryId == null || p.categoryId == filter.categoryId))
        p,
  ];
}

/// Totals of a list: spent and received, own transfers left out (BR-OWN-03).
({Decimal spent, Decimal received}) totalsOf(List<Payment> payments) {
  var spent = Decimal.zero;
  var received = Decimal.zero;
  for (final p in payments) {
    if (p.ownTransfer) continue;
    if (p.type == PaymentType.received) {
      received += p.amount;
    } else {
      spent += p.amount;
    }
  }
  return (spent: spent, received: received);
}
