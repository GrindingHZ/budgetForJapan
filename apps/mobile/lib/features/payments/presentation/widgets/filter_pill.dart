import 'package:flutter/material.dart';

import '../../../../core/theme/tokens.dart';

/// A filter choice in a horizontal row: grey pill, primary wash when
/// selected (the PeriodChips look).
class FilterPill extends StatelessWidget {
  const FilterPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.leading,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.only(right: AppSpace.s8),
      child: Semantics(
        selected: selected,
        button: true,
        child: Material(
          color: selected ? c.bgPrimaryWash : c.bgSecondary,
          shape: const StadiumBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (leading != null) ...[
                    leading!,
                    const SizedBox(width: AppSpace.s8),
                  ],
                  Text(
                    label,
                    style: AppText.label1.copyWith(
                      color: selected ? c.fgPrimary : c.fg,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
