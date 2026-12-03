import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../l10n/l10n.dart';
import '../network/api_client.dart';
import '../theme/tokens.dart';

/// App-wide notices from API responses: TR-NET-08 "Update the app to keep
/// syncing" (426) and TR-NET-10 "Your phone's clock is off" (Date header off
/// by more than 5 minutes). [onUpdateTap] opens the updater.
class ServerNoticeBanner extends ConsumerWidget {
  const ServerNoticeBanner({super.key, required this.child, this.onUpdateTap});

  final Widget child;
  final VoidCallback? onUpdateTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final upgrade = ref.watch(upgradeRequiredProvider);
    final skew = ref.watch(clockSkewProvider);
    final shown = upgrade || skew;
    final c = context.colors;
    final l = context.l10n;
    Widget bar(
      Key key,
      Color bg,
      Color fg,
      IconData icon,
      String text,
      VoidCallback? onTap,
    ) => Material(
      color: bg,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.gutter,
            vertical: AppSpace.s8,
          ),
          child: Row(
            children: [
              Icon(icon, size: AppSize.iconS + 2, color: fg),
              const SizedBox(width: AppSpace.s8),
              Expanded(
                child: Text(
                  text,
                  key: key,
                  style: AppText.label1.copyWith(color: fg),
                ),
              ),
              if (onTap != null)
                Icon(
                  PhosphorIconsRegular.caretRight,
                  size: AppSize.iconS,
                  color: fg,
                ),
            ],
          ),
        ),
      ),
    );
    // One tree shape whether or not a banner shows: [child] holds the router,
    // and moving it would rebuild every open screen and lose its state.
    return Column(
      children: [
        if (shown)
          Material(
            color: upgrade ? c.bgNegative : c.bgWarning,
            child: SafeArea(
              bottom: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (upgrade)
                    bar(
                      const Key('banner-upgrade'),
                      c.bgNegative,
                      c.fgOnPrimary,
                      PhosphorIconsRegular.downloadSimple,
                      l.updateRequiredBanner,
                      onUpdateTap,
                    ),
                  if (skew)
                    bar(
                      const Key('banner-clock'),
                      c.bgWarning,
                      LightSpectrum.gray100,
                      PhosphorIconsRegular.clock,
                      l.clockSkewBanner,
                      null,
                    ),
                ],
              ),
            ),
          ),
        Expanded(
          key: const ValueKey('server-notice-child'),
          child: MediaQuery.removePadding(
            context: context,
            removeTop: shown,
            child: child,
          ),
        ),
      ],
    );
  }
}
