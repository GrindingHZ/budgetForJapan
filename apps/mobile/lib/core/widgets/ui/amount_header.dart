import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../theme/tokens.dart';

/// Balance block: muted label, large tabular amount, coloured delta line.
class AmountHeader extends StatelessWidget {
  const AmountHeader({
    super.key,
    required this.amount,
    this.label,
    this.delta,
    this.deltaPositive,
    this.deltaIcon,
    this.trailing,
  });

  final String amount;
  final String? label;

  /// e.g. "RM 120.00 (12%) this month".
  final String? delta;

  /// true = green up arrow, false = red down arrow, null = muted, no arrow.
  final bool? deltaPositive;

  /// Replaces the arrow implied by [deltaPositive] (e.g. spending more is
  /// red but still goes up).
  final IconData? deltaIcon;

  /// e.g. a [CircleIconButton] to collapse the balance.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final deltaColor = switch (deltaPositive) {
      true => c.fgPositive,
      false => c.fgNegative,
      null => c.fgMuted,
    };
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (label != null)
                Text(label!, style: AppText.label2.copyWith(color: c.fgMuted)),
              Text(amount, style: AppText.amountLarge.copyWith(color: c.fg)),
              if (delta != null)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (deltaIcon != null || deltaPositive != null) ...[
                      Icon(
                        deltaIcon ??
                            (deltaPositive!
                                ? PhosphorIconsBold.arrowUpRight
                                : PhosphorIconsBold.arrowDownRight),
                        size: AppSize.iconS - 2,
                        color: deltaColor,
                      ),
                      const SizedBox(width: AppSpace.s4),
                    ],
                    Flexible(
                      child: Text(
                        delta!,
                        style: AppText.money(
                          AppText.label1,
                        ).copyWith(color: deltaColor),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
        ?trailing,
      ],
    );
  }
}

/// A small icon button in a grey circle (collapse, swap, more).
class CircleIconButton extends StatelessWidget {
  const CircleIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.tooltip,
    this.size = AppSize.controlCompact,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return IconButton(
      onPressed: onPressed,
      tooltip: tooltip,
      style: IconButton.styleFrom(
        backgroundColor: c.bgSecondary,
        foregroundColor: c.fg,
        fixedSize: Size.square(size),
        minimumSize: Size.square(size),
        tapTargetSize: MaterialTapTargetSize.padded,
      ),
      iconSize: size * 0.5,
      icon: Icon(icon),
    );
  }
}
