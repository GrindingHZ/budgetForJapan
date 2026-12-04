import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../providers/developer_options_provider.dart';
import '../widgets/dev_data_tools.dart';
import '../widgets/settings_tiles.dart';
import '../../../../core/widgets/page_parts.dart';

/// Settings → Developer options: sync status, the notification log,
/// troubleshooting, the manual update check and the data tools (waiting
/// payments, a sample year, delete all data).
class DeveloperOptionsScreen extends ConsumerWidget {
  const DeveloperOptionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final on = ref.watch(developerOptionsProvider).value ?? true;
    return Scaffold(
      appBar: const AppTopBar(),
      body: ListView(
        padding: const EdgeInsets.only(bottom: AppSpace.s32),
        children: [
          LargeTitle(l.developerOptionsTitle),
          const SizedBox(height: AppSpace.s8),
          ListCell.toggle(
            key: const Key('dev-options-switch'),
            title: l.developerOptionsUse,
            value: on,
            onChanged: (v) async {
              await ref.read(developerOptionsProvider.notifier).set(v);
              if (!v && context.mounted && context.canPop()) context.pop();
            },
          ),
          SettingsHeader(l.developerToolsSection),
          SettingsLink(
            key: const Key('dev-sync'),
            title: l.settingsSync,
            route: Routes.sync,
          ),
          SettingsLink(
            key: const Key('dev-notification-log'),
            title: l.notificationLogTitle,
            route: Routes.notificationLog,
          ),
          SettingsLink(
            key: const Key('dev-troubleshooting'),
            title: l.troubleshootingTitle,
            route: Routes.troubleshooting,
          ),
          SettingsLink(
            key: const Key('dev-updates'),
            title: l.settingsUpdates,
            route: Routes.updates,
          ),
          SettingsLink(
            key: const Key('dev-design-system'),
            title: l.developerDesignSystem,
            route: Routes.designSystem,
          ),
          const DevDataTools(),
        ],
      ),
    );
  }
}
