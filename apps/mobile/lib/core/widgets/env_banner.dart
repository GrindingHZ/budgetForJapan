import 'package:flutter/material.dart';

import '../config/env.dart';
import '../l10n/l10n.dart';
import '../theme/tokens.dart';

/// TR-NET-11: non-prod builds show a thin banner with ENV_NAME and the API host
/// on every screen. [show] is for tests.
class EnvBanner extends StatelessWidget {
  const EnvBanner({super.key, required this.child, this.show});

  final Widget child;
  final bool? show;

  @override
  Widget build(BuildContext context) {
    if (!(show ?? Env.showBanner)) return child;
    final c = context.colors;
    final text = context.l10n.envBanner(Env.envName.toUpperCase(), Env.apiHost);
    return Column(
      children: [
        Material(
          color: c.bgWarning,
          child: SafeArea(
            bottom: false,
            child: SizedBox(
              height: 18,
              width: double.infinity,
              child: Center(
                child: Text(
                  text,
                  key: const Key('env-banner'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textScaler: TextScaler.noScaling,
                  style: AppText.money(AppText.caption).copyWith(
                    color: LightSpectrum.gray100,
                    fontSize: 11,
                    height: 1,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ),
        Expanded(
          child: MediaQuery.removePadding(
            context: context,
            removeTop: true,
            child: child,
          ),
        ),
      ],
    );
  }
}
