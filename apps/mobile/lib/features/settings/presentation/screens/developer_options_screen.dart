import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../providers/developer_options_provider.dart';
import '../widgets/settings_tiles.dart';
import '../../../../core/widgets/page_parts.dart';

/// Settings → Developer options: sync status, the notification log,
/// troubleshooting and the manual update check.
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
            media: const IconCircle(PhosphorIconsRegular.code),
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
            icon: PhosphorIconsRegular.arrowsClockwise,
            title: l.settingsSync,
            route: Routes.sync,
          ),
          SettingsLink(
            key: const Key('dev-notification-log'),
            icon: PhosphorIconsRegular.listBullets,
            title: l.notificationLogTitle,
            route: Routes.notificationLog,
          ),
          SettingsLink(
            key: const Key('dev-troubleshooting'),
            icon: PhosphorIconsRegular.wrench,
            title: l.troubleshootingTitle,
            route: Routes.troubleshooting,
          ),
          SettingsLink(
            key: const Key('dev-updates'),
            icon: PhosphorIconsRegular.downloadSimple,
            title: l.settingsUpdates,
            route: Routes.updates,
          ),
          SettingsLink(
            key: const Key('dev-design-system'),
            icon: PhosphorIconsRegular.palette,
            title: l.developerDesignSystem,
            route: Routes.designSystem,
          ),
        ],
      ),
    );
  }
}
