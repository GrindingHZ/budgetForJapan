import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/theme/tokens.dart';

/// A Coinbase detail row: muted label on the left, the value right-aligned,
/// a chevron when tapping it edits the value.
class DetailRow extends StatelessWidget {
  const DetailRow({
    super.key,
    required this.label,
    required this.value,
    this.leading,
    this.placeholder = false,
    this.onTap,
  });

  final String label;
  final String value;

  /// Before the value, e.g. a category dot.
  final Widget? leading;

  /// The value is a hint ("Add a note"), shown muted.
  final bool placeholder;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSize.control),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.gutter,
          vertical: AppSpace.s12,
        ),
        child: Row(
          children: [
            Text(label, style: AppText.body.copyWith(color: c.fgMuted)),
            const SizedBox(width: AppSpace.s16),
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (leading != null) ...[
                    leading!,
                    const SizedBox(width: AppSpace.s8),
                  ],
                  Flexible(
                    child: Text(
                      value,
                      textAlign: TextAlign.end,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.money(AppText.body).copyWith(
                        color: placeholder ? c.fgMuted : c.fg,
                        fontWeight: placeholder
                            ? FontWeight.w400
                            : FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (onTap != null) ...[
              const SizedBox(width: AppSpace.s8),
              Icon(
                PhosphorIconsRegular.caretRight,
                size: AppSize.iconS,
                color: c.fgMuted,
              ),
            ],
          ],
        ),
      ),
    );
    if (onTap == null) return row;
    return InkWell(onTap: onTap, child: row);
  }
}
