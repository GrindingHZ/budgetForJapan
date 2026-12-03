import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../features/categories/domain/entities/category.dart';
import '../../features/payments/domain/entities/payment.dart';
import '../l10n/l10n.dart';
import '../theme/tokens.dart';
import '../utils/date_labels.dart';
import '../utils/money.dart';
import '../utils/periods.dart';
import 'category_widgets.dart';
import 'ui/ui.dart';

/// One saved payment in a list: category icon, shop, category and time, the
/// amount at the end (received green with "+", own transfers muted).
class PaymentRow extends StatelessWidget {
  const PaymentRow({
    super.key,
    required this.payment,
    required this.category,
    required this.now,
    this.onTap,
    this.timeOnly = false,
  });

  final Payment payment;
  final Category? category;
  final DateTime now;
  final VoidCallback? onTap;

  /// "12:40" instead of "30 Nov, 12:40", for lists grouped by day.
  final bool timeOnly;

  static final _time = DateFormat('HH:mm', 'en_US');

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    final shop = payment.counterpartyName.isEmpty
        ? l.unknownShop
        : payment.counterpartyName;
    final description = [
      category?.name ?? l.uncategorized,
      timeOnly
          ? _time.format(Myt.wallOfMs(payment.paidAt))
          : DateLabels.dayTime(payment.paidAt, now: now),
      if (payment.ownTransfer) l.ownTransfer,
    ].join(' · ');
    final received = payment.type.isReceived;
    return ListCell(
      key: Key('payment-${payment.id}'),
      onTap: onTap,
      media: CategoryIcon(category: category),
      title: shop,
      description: description,
      value: Money.signed(payment.amount, received: received),
      valueColor: payment.ownTransfer
          ? c.fgMuted
          : (received ? c.fgPositive : c.fg),
    );
  }
}
