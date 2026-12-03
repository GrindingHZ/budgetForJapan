import 'package:flutter/material.dart';

import '../../theme/tokens.dart';
import 'buttons.dart';
import 'icon_circle.dart';

/// Centred empty or error state: icon in a tinted circle, title, body and an
/// optional action. No illustrations.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.body,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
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
          IconCircle.primary(icon, size: 64),
          const SizedBox(height: AppSpace.s16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppText.title3.copyWith(color: c.fg),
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
