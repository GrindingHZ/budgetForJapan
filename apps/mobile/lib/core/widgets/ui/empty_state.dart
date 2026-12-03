import 'package:flutter/material.dart';

import '../../theme/tokens.dart';
import 'buttons.dart';
import 'icon_circle.dart';
import 'illustration.dart';

/// Centred empty or error state: an illustration (or an icon in a tinted
/// circle), title, body and an optional action.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    this.icon,
    this.illustration,
    required this.title,
    this.body,
    this.actionLabel,
    this.onAction,
  });

  final IconData? icon;

  /// Shown instead of [icon] when set.
  final BoLuiIllustration? illustration;
  final String title;
  final String? body;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.s32,
        vertical: AppSpace.s40,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (illustration != null) ...[
            Illustration(illustration!, size: 160),
            const SizedBox(height: AppSpace.s24),
          ] else if (icon != null) ...[
            IconCircle.primary(icon!, size: 64),
            const SizedBox(height: AppSpace.s16),
          ],
          Text(
            title,
            textAlign: TextAlign.center,
            style: (illustration != null ? AppText.title2 : AppText.title3)
                .copyWith(color: c.fg),
          ),
          if (body != null) ...[
            const SizedBox(height: AppSpace.s8),
            Text(
              body!,
              textAlign: TextAlign.center,
              style: AppText.body.copyWith(color: c.fgMuted),
            ),
          ],
          if (actionLabel != null) ...[
            const SizedBox(height: AppSpace.s24),
            SecondaryButton(
              label: actionLabel!,
              onPressed: onAction,
              expand: false,
              compact: true,
            ),
          ],
        ],
      ),
    );
  }
}
