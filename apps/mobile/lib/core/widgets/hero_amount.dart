import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';

import '../theme/tokens.dart';
import '../utils/money.dart';

/// A large amount in the [BigAmount] look: muted "RM", tabular number. Spent
/// in `fg`, received green with "+", [muted] (own transfer) all muted. Reads
/// as one text ("+ RM 12.50"), shrinks to fit its width.
class HeroAmount extends StatelessWidget {
  const HeroAmount({
    super.key,
    required this.amount,
    required this.received,
    this.muted = false,
    this.style = AppText.display2,
  });

  final Decimal amount;
  final bool received;
  final bool muted;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final color = muted ? c.fgMuted : (received ? c.fgPositive : c.fg);
    final base = AppText.money(style);
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerStart,
      child: Text.rich(
        TextSpan(
          style: base.copyWith(color: color),
          children: [
            if (received) const TextSpan(text: '+ '),
            TextSpan(
              text: 'RM ',
              style: TextStyle(color: c.fgMuted),
            ),
            TextSpan(text: Money.grouped(amount)),
          ],
        ),
        maxLines: 1,
      ),
    );
  }
}
