import 'package:decimal/decimal.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/repositories.dart';
import '../../../../core/utils/periods.dart';
import '../../domain/entities/payment.dart';

/// One saved payment, live. Null when it is missing or deleted.
final paymentByIdProvider = StreamProvider.autoDispose.family<Payment?, String>(
  (ref, id) => ref.watch(paymentRepositoryProvider).watchById(id),
);

/// A payment among the payments of the same type to or from the same
/// counterparty (BR-KEY-01) in its MYT month: "3rd payment to Tealive this
/// month · RM 29.40 in total".
class CounterpartyMonth {
  const CounterpartyMonth({
    required this.month,
    required this.ordinal,
    required this.count,
    required this.total,
  });

  final YearMonth month;

  /// The payment's place by time, from 1.
  final int ordinal;
  final int count;
  final Decimal total;
}

/// Null when the payment has no counterparty key.
final counterpartyMonthProvider = StreamProvider.autoDispose
    .family<CounterpartyMonth?, Payment>((ref, p) {
      if (p.counterpartyKey.isEmpty) return Stream.value(null);
      final month = YearMonth.ofInstant(
        DateTime.fromMillisecondsSinceEpoch(p.paidAt, isUtc: true),
      );
      final (start, end) = month.rangeMs;
      return ref.watch(paymentRepositoryProvider).watchInRange(start, end).map((
        list,
      ) {
        final same =
            [
              for (final q in list)
                if (q.counterpartyKey == p.counterpartyKey && q.type == p.type)
                  q,
            ]..sort((a, b) {
              final t = a.paidAt.compareTo(b.paidAt);
              if (t != 0) return t;
              final c = a.createdAt.compareTo(b.createdAt);
              return c != 0 ? c : a.id.compareTo(b.id);
            });
        final i = same.indexWhere((q) => q.id == p.id);
        if (i < 0) return null;
        return CounterpartyMonth(
          month: month,
          ordinal: i + 1,
          count: same.length,
          total: same.fold(Decimal.zero, (sum, q) => sum + q.amount),
        );
      });
    });
