import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';

import '../theme/tokens.dart';
import '../utils/money.dart';

/// An amount with tabular figures: "RM 12.50", or "+ RM 12.50" in the received colour.
class MoneyText extends StatelessWidget {
  const MoneyText(
    this.amount, {
    super.key,
    this.received = false,
    this.style,
    this.muted = false,
  });

  final Decimal amount;
  final bool received;
  final TextStyle? style;

  /// Own transfers show in the muted colour.
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final c = BoLuiColors.of(context);
    final base = style ?? Theme.of(context).textTheme.bodyLarge!;
    return Text(
      Money.signed(amount, received: received),
      style: base.copyWith(
        color: muted ? c.muted : (received ? c.received : c.spent),
        fontFeatures: BoLuiType.tabular,
        fontWeight: base.fontWeight ?? FontWeight.w700,
      ),
    );
  }
}
