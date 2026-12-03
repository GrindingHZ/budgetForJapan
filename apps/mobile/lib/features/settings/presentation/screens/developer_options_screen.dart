import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/router/routes.dart';
import '../providers/developer_options_provider.dart';
import '../widgets/settings_tiles.dart';

/// Settings → Developer options: sync status, the notification log,
/// troubleshooting and the manual update check.
class DeveloperOptionsScreen extends ConsumerWidget {
  const DeveloperOptionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final on = ref.watch(developerOptionsProvider).value ?? true;
    return Scaffold(
      appBar: AppBar(title: Text(l.developerOptionsTitle)),
      body: ListView(
        children: [
          SwitchListTile(
            key: const Key('dev-options-switch'),
            title: Text(l.developerOptionsUse),
            value: on,
            onChanged: (v) async {
              await ref.read(developerOptionsProvider.notifier).set(v);
              if (!v && context.mounted && context.canPop()) context.pop();
            },
          ),
          const Divider(),
          SettingsLink(
            key: const Key('dev-sync'),
            icon: Icons.sync,
            title: l.settingsSync,
            route: Routes.sync,
          ),
          SettingsLink(
            key: const Key('dev-notification-log'),
            icon: Icons.list_alt,
            title: l.notificationLogTitle,
            route: Routes.notificationLog,
          ),
          SettingsLink(
            key: const Key('dev-troubleshooting'),
            icon: Icons.build_outlined,
            title: l.troubleshootingTitle,
            route: Routes.troubleshooting,
          ),
          SettingsLink(
            key: const Key('dev-updates'),
            icon: Icons.system_update_outlined,
            title: l.settingsUpdates,
            route: Routes.updates,
          ),
          SettingsLink(
            key: const Key('dev-design-system'),
            icon: Icons.palette_outlined,
            title: l.developerDesignSystem,
            route: Routes.designSystem,
          ),
        ],
      ),
    );
  }
}
