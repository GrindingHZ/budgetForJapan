import 'package:flutter/material.dart';

import '../../../../core/di/app_state.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/tokens.dart';

/// Green "Tracking payments" or red "Tracking stopped – Fix" (BR-BG-04, TC-BG-06).
class TrackingPill extends StatelessWidget {
  const TrackingPill({super.key, required this.status, required this.onFix});

  final TrackingStatus? status;
  final VoidCallback onFix;

  @override
  Widget build(BuildContext context) {
    final c = SakuColors.of(context);
    final l = context.l10n;
    final s = status;
    if (s == null) return const SizedBox(height: 36);
    final ok = s.isTracking;
    final color = ok ? c.received : c.danger;
    return Semantics(
      container: true,
      child: InkWell(
        key: const Key('tracking-pill'),
        borderRadius: BorderRadius.circular(SakuSpace.chipRadius),
        onTap: ok ? null : onFix,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: SakuSpace.m - 4,
            vertical: SakuSpace.s,
          ),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(SakuSpace.chipRadius),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                ok ? Icons.check_circle : Icons.error_outline,
                size: 16,
                color: color,
              ),
              const SizedBox(width: SakuSpace.s),
              Text(
                ok ? l.trackingOn : '${l.trackingOff} – ${l.trackingFix}',
                style: SakuType.label.copyWith(color: color),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
