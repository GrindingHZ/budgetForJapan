import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/di/session.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../widgets/settings_tiles.dart';
import '../../../../core/widgets/page_parts.dart';

/// Me (ui-direction.md): who is signed in, Insights and Settings.
class MeScreen extends ConsumerWidget {
  const MeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = context.colors;
    final profile = ref.watch(signedInProfileProvider);
    final me = profile.value;
    return Scaffold(
      appBar: AppTopBar(
        nav: TopBarNav.none,
        action: TopBarIcon(
          key: const Key('me-settings-action'),
          icon: PhosphorIconsRegular.gear,
          tooltip: l.settingsOpen,
          onPressed: () => context.push(Routes.settings),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: AppSpace.s32),
        children: [
          if (profile.isLoading)
            const SkeletonListCell()
          else
            InkWell(
              key: const Key('me-profile'),
              onTap: () => context.push(Routes.account),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.gutter,
                  AppSpace.s8,
                  AppSpace.gutter,
                  AppSpace.s16,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        ProfileAvatar(name: me?.displayName),
                        const SizedBox(width: AppSpace.s16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                me?.displayName ?? l.meSignedOut,
                                style: AppText.title2.copyWith(color: c.fg),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                me == null
                                    ? l.meSignedOutBody
                                    : '@${me.username ?? ''}',
                                style: AppText.body.copyWith(color: c.fgMuted),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        if (me != null)
                          Icon(
                            PhosphorIconsRegular.caretRight,
                            size: AppSize.iconS + 4,
                            color: c.fgMuted,
                          ),
                      ],
                    ),
                    if (me == null) ...[
                      const SizedBox(height: AppSpace.s16),
                      PrimaryButton(
                        key: const Key('me-sign-in'),
                        label: l.accountSignIn,
                        onPressed: () => context.push(Routes.signIn),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          SettingsLink(
            icon: PhosphorIconsRegular.chartLineUp,
            title: l.insights,
            description: l.meInsightsBody,
            route: Routes.insights,
          ),
          SettingsLink(
            key: const Key('me-settings'),
            icon: PhosphorIconsRegular.gear,
            title: l.settingsTitle,
            description: l.meSettingsBody,
            route: Routes.settings,
          ),
        ],
      ),
    );
  }
}
