import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../theme/tokens.dart';

/// Shows a floating inverse toast with an optional icon and action, replacing
/// any toast already showing.
ScaffoldFeatureController<SnackBar, SnackBarClosedReason> showToast(
  BuildContext context,
  String message, {
  String? actionLabel,
  VoidCallback? onAction,
  IconData? icon,
  bool error = false,
  Duration duration = const Duration(seconds: 4),
}) {
  final c = context.colors;
  final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
  final lead = icon ?? (error ? PhosphorIconsFill.warningCircle : null);
  return messenger.showSnackBar(
    SnackBar(
      duration: duration,
      content: Row(
        children: [
          if (lead != null) ...[
            Icon(
              lead,
              size: AppSize.iconM - 4,
              color: error ? c.fgNegative : c.fgInverse,
            ),
            const SizedBox(width: AppSpace.s12),
          ],
          Expanded(child: Text(message)),
        ],
      ),
      action: actionLabel == null
          ? null
          : SnackBarAction(label: actionLabel, onPressed: onAction ?? () {}),
    ),
  );
}
