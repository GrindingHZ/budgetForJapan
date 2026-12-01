import 'package:flutter/material.dart';

import '../../features/categories/domain/entities/category.dart';
import '../../features/payments/domain/entities/payment.dart';
import '../l10n/l10n.dart';
import '../theme/tokens.dart';
import '../utils/date_labels.dart';
import 'category_widgets.dart';
import 'money_text.dart';

/// One saved payment in a list: shop, category and time, amount on the right.
class PaymentRow extends StatelessWidget {
  const PaymentRow({
    super.key,
    required this.payment,
    required this.category,
    required this.now,
    this.onTap,
  });

  final Payment payment;
  final Category? category;
  final DateTime now;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = BoLuiColors.of(context);
    final shop = payment.counterpartyName.isEmpty
        ? l.unknownShop
        : payment.counterpartyName;
    final subtitle = [
      category?.name ?? l.uncategorized,
      DateLabels.dayTime(payment.paidAt, now: now),
      if (payment.ownTransfer) l.ownTransfer,
    ].join(' · ');
    return ListTile(
      key: Key('payment-${payment.id}'),
      onTap: onTap,
      leading: CircleAvatar(
        radius: 18,
        backgroundColor: colorFromHex(
          category?.colorHex ?? Uncategorized.colorHex,
        ).withValues(alpha: 0.15),
        child: CategoryDot(category: category, size: 12),
      ),
      title: Text(shop, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        subtitle,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: BoLuiType.caption.copyWith(color: c.muted),
      ),
      trailing: MoneyText(
        payment.amount,
        received: payment.type.isReceived,
        muted: payment.ownTransfer,
      ),
    );
  }
}
