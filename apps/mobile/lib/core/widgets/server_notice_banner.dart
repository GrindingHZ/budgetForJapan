import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
    final c = BoLuiColors.of(context);
    final l = context.l10n;
    Widget bar(Key key, Color color, String text, VoidCallback? onTap) =>
        Material(
          color: color,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: BoLuiSpace.m,
                vertical: BoLuiSpace.xs,
              ),
              child: Text(
                text,
                key: key,
                textAlign: TextAlign.center,
                style: BoLuiType.label.copyWith(color: Colors.white),
              ),
            ),
          ),
        );
    // One tree shape whether or not a banner shows: [child] holds the router,
    // and moving it would rebuild every open screen and lose its state.
    return Column(
      children: [
        if (shown)
          SafeArea(
            bottom: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (upgrade)
                  bar(
                    const Key('banner-upgrade'),
                    c.danger,
                    l.updateRequiredBanner,
                    onUpdateTap,
                  ),
                if (skew)
                  bar(
                    const Key('banner-clock'),
                    c.warn,
                    l.clockSkewBanner,
                    null,
                  ),
              ],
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
