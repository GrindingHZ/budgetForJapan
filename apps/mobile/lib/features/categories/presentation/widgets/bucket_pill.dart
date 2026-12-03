import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/bucket_widgets.dart';
import '../../domain/entities/category.dart';

/// A bucket as a status pill in its own colour ("Wants ▾").
class BucketPill extends StatelessWidget {
  const BucketPill({super.key, required this.bucket, this.dropdown = false});

  final Bucket bucket;

  /// Adds a caret: the pill opens a menu.
  final bool dropdown;

  @override
  Widget build(BuildContext context) {
    final color = bucket.color(context.colors);
    return Container(
      constraints: const BoxConstraints(minHeight: AppSpace.s32),
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s12),
      decoration: ShapeDecoration(
        color: color.withValues(alpha: 0.12),
        shape: const StadiumBorder(),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            bucket.label(context.l10n),
            style: AppText.label1.copyWith(color: color),
          ),
          if (dropdown) ...[
            const SizedBox(width: AppSpace.s4),
            Icon(PhosphorIconsBold.caretDown, size: 12, color: color),
          ],
        ],
      ),
    );
  }
}
