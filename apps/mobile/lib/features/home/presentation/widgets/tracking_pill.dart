import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/di/app_state.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/ui/ui.dart';

/// "Tracking payments" as a green pill, or a "Tracking stopped" card with Fix
/// (BR-BG-04, TC-BG-06). Nothing until the status is known.
class TrackingPill extends StatelessWidget {
  const TrackingPill({super.key, required this.status, required this.onFix});

  final TrackingStatus? status;
  final VoidCallback onFix;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final s = status;
    if (s == null) return const SizedBox.shrink();
    if (s.isTracking) {
      return Align(
        alignment: AlignmentDirectional.centerStart,
        child: StatusPill(
          key: const Key('tracking-pill'),
          label: l.trackingOn,
          tone: StatusTone.positive,
          icon: PhosphorIconsFill.checkCircle,
        ),
      );
    }
    return Semantics(
      container: true,
      child: PromoCard(
        key: const Key('tracking-stopped'),
        media: const _WarningCircle(),
        title: l.trackingOff,
        body: l.trackingNoAccess,
        actionLabel: l.trackingFix,
        onAction: onFix,
      ),
    );
  }
}

class _WarningCircle extends StatelessWidget {
  const _WarningCircle();

  @override
  Widget build(BuildContext context) => IconCircle.category(
    PhosphorIconsRegular.warning,
    tint: context.colors.fgNegative,
  );
}
