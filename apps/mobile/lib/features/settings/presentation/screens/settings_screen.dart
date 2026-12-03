import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/di/app_state.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../providers/developer_options_provider.dart';
import '../widgets/settings_tiles.dart';
import '../../../../core/widgets/page_parts.dart';

/// Settings (spec 10.1 Settings list), grouped. The technical screens live in
/// Developer options, shown once it is turned on in About.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = context.colors;
    final tracking = ref.watch(trackingStatusProvider).value;
    final developer = ref.watch(developerOptionsProvider).value ?? false;
    return Scaffold(
      appBar: const AppTopBar(),
      body: ListView(
        padding: const EdgeInsets.only(bottom: AppSpace.s32),
        children: [
          LargeTitle(l.settingsTitle),
          SettingsHeader(
            l.settingsPaymentsSection,
            key: const Key('settings-payments'),
          ),
          if (tracking != null && !tracking.isTracking)
            ListCell(
              key: const Key('settings-tracking-off'),
              media: IconCircle.category(
                PhosphorIconsRegular.warningCircle,
                tint: c.fgNegative,
              ),
              title: l.trackingOff,
              end: StatusPill(label: l.trackingFix, tone: StatusTone.negative),
              chevron: true,
              onTap: () => context.push(Routes.troubleshooting),
            ),
          SettingsLink(
            key: const Key('settings-payment-apps'),
            icon: PhosphorIconsRegular.squaresFour,
            title: l.paymentAppsTitle,
            route: Routes.paymentApps,
          ),
          SettingsLink(
            icon: PhosphorIconsRegular.wallet,
            title: l.settingsMyAccounts,
            route: Routes.myAccounts,
          ),
          SettingsLink(
            icon: PhosphorIconsRegular.tag,
            title: l.settingsCategories,
            route: Routes.categories,
          ),
          SettingsHeader(
            l.settingsAccountSection,
            key: const Key('settings-account'),
          ),
          SettingsLink(
            icon: PhosphorIconsRegular.user,
            title: l.settingsAccount,
            route: Routes.account,
          ),
          SettingsLink(
            icon: PhosphorIconsRegular.bell,
            title: l.settingsNotifications,
            route: Routes.notifications,
          ),
          SettingsLink(
            icon: PhosphorIconsRegular.shieldCheck,
            title: l.settingsPrivacy,
            route: Routes.privacy,
          ),
          SettingsHeader(l.settingsAbout, key: const Key('settings-about')),
          SettingsLink(
            key: const Key('settings-about-app'),
            icon: PhosphorIconsRegular.info,
            title: l.settingsAboutApp,
            route: Routes.about,
          ),
          ListCell.navigation(
            media: const IconCircle(PhosphorIconsRegular.fileText),
            title: l.settingsLicences,
            onTap: () =>
                showLicensePage(context: context, applicationName: l.appTitle),
          ),
          if (developer)
            SettingsLink(
              key: const Key('settings-developer-options'),
              icon: PhosphorIconsRegular.code,
              title: l.developerOptionsTitle,
              route: Routes.developerOptions,
            ),
        ],
      ),
    );
  }
}
