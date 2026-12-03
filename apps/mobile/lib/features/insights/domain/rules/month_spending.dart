import 'package:decimal/decimal.dart';

import '../../../../core/utils/periods.dart';
import '../../../categories/domain/entities/category.dart';
import '../../../payments/domain/entities/payment.dart';
import '../../../payments/domain/entities/payment_type.dart';

/// Spending per MYT month, by the rule of Home and the plan (BR-BUD-02/05/06):
/// Spent, not deleted, not an own transfer, not in a Savings-bucket category.
Map<YearMonth, Decimal> spendingByMonth(
  Iterable<Payment> payments,
  Map<String, Category> categories,
) {
  final out = <YearMonth, Decimal>{};
  for (final p in payments) {
    if (p.isDeleted || p.ownTransfer || p.type != PaymentType.spent) continue;
    final c = p.categoryId == null ? null : categories[p.categoryId];
    final bucket = c != null && c.type == PaymentType.spent ? c.bucket : null;
    if (bucket == Bucket.savings) continue;
    final m = YearMonth.ofInstant(
      DateTime.fromMillisecondsSinceEpoch(p.paidAt, isUtc: true),
    );
    out[m] = (out[m] ?? Decimal.zero) + p.amount;
  }
  return out;
}

/// How one month's spending compares with the month before.
class SpendChange {
  const SpendChange({required this.difference, required this.percent});

  /// This month − the month before; negative when less was spent.
  final Decimal difference;

  /// |difference| ÷ the month before, in whole percent, half rounded up.
  final int percent;

  bool get up => difference > Decimal.zero;

  /// Less than half a percent either way.
  bool get flat => percent == 0;

  /// Null when there is nothing to compare with (no spending the month before).
  static SpendChange? of(Decimal now, Decimal before) {
    if (before <= Decimal.zero) return null;
    final difference = now - before;
    final share = (difference.abs() * Decimal.fromInt(100) / before).toDecimal(
      scaleOnInfinitePrecision: 4,
    );
    return SpendChange(
      difference: difference,
      percent: share.round().toBigInt().toInt(),
    );
  }
}
