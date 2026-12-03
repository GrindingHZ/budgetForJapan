import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/session.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/tokens.dart';
import '../widgets/settings_tiles.dart';

/// Me (ui-direction.md): who is signed in, Insights and Settings.
class MeScreen extends ConsumerWidget {
  const MeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final profile = ref.watch(signedInProfileProvider);
    final me = profile.value;
    return Scaffold(
      appBar: AppBar(
        title: Text(l.meTitle),
        actions: [
          IconButton(
            key: const Key('me-settings-action'),
            tooltip: l.settingsOpen,
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push(Routes.settings),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: BoLuiSpace.s),
        children: [
          if (!profile.isLoading)
            ListTile(
              key: const Key('me-profile'),
              leading: CircleAvatar(
                child: me == null
                    ? const Icon(Icons.person_outline)
                    : Text(
                        me.displayName.isEmpty
                            ? '?'
                            : me.displayName.characters.first.toUpperCase(),
                      ),
              ),
              title: Text(me?.displayName ?? l.meSignedOut),
              subtitle: me?.username == null ? null : Text('@${me!.username}'),
              trailing: me == null
                  ? TextButton(
                      key: const Key('me-sign-in'),
                      onPressed: () => context.push(Routes.signIn),
                      child: Text(l.accountSignIn),
                    )
                  : const Icon(Icons.chevron_right),
              onTap: () => context.push(Routes.account),
            ),
          const Divider(),
          SettingsLink(
            icon: Icons.insights_outlined,
            title: l.insights,
            route: Routes.insights,
          ),
          SettingsLink(
            key: const Key('me-settings'),
            icon: Icons.settings_outlined,
            title: l.settingsTitle,
            route: Routes.settings,
          ),
        ],
      ),
    );
  }
}
