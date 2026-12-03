import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/app_state.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/tokens.dart';
import '../providers/developer_options_provider.dart';
import '../widgets/settings_tiles.dart';

/// Settings (spec 10.1 Settings list), grouped. The technical screens live in
/// Developer options, shown once it is turned on in About.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = BoLuiColors.of(context);
    final tracking = ref.watch(trackingStatusProvider).value;
    final developer = ref.watch(developerOptionsProvider).value ?? false;
    return Scaffold(
      appBar: AppBar(title: Text(l.settingsTitle)),
      body: ListView(
        padding: const EdgeInsets.only(bottom: BoLuiSpace.l),
        children: [
          SettingsHeader(
            l.settingsPaymentsSection,
            key: const Key('settings-payments'),
          ),
          if (tracking != null && !tracking.isTracking)
            ListTile(
              key: const Key('settings-tracking-off'),
              leading: Icon(Icons.error_outline, color: c.danger),
              title: Text(l.trackingOff, style: TextStyle(color: c.danger)),
              trailing: Text(
                l.trackingFix,
                style: BoLuiType.label.copyWith(color: c.danger),
              ),
              onTap: () => context.push(Routes.troubleshooting),
            ),
          SettingsLink(
            key: const Key('settings-payment-apps'),
            icon: Icons.apps,
            title: l.paymentAppsTitle,
            route: Routes.paymentApps,
          ),
          SettingsLink(
            icon: Icons.account_balance_wallet_outlined,
            title: l.settingsMyAccounts,
            route: Routes.myAccounts,
          ),
          SettingsLink(
            icon: Icons.category_outlined,
            title: l.settingsCategories,
            route: Routes.categories,
          ),
          const Divider(),
          SettingsHeader(
            l.settingsAccountSection,
            key: const Key('settings-account'),
          ),
          SettingsLink(
            icon: Icons.person_outline,
            title: l.settingsAccount,
            route: Routes.account,
          ),
          SettingsLink(
            icon: Icons.notifications_outlined,
            title: l.settingsNotifications,
            route: Routes.notifications,
          ),
          SettingsLink(
            icon: Icons.privacy_tip_outlined,
            title: l.settingsPrivacy,
            route: Routes.privacy,
          ),
          const Divider(),
          SettingsHeader(l.settingsAbout, key: const Key('settings-about')),
          SettingsLink(
            key: const Key('settings-about-app'),
            icon: Icons.info_outline,
            title: l.settingsAboutApp,
            route: Routes.about,
          ),
          ListTile(
            leading: const Icon(Icons.description_outlined),
            title: Text(l.settingsLicences),
            trailing: const Icon(Icons.chevron_right),
            onTap: () =>
                showLicensePage(context: context, applicationName: l.appTitle),
          ),
          if (developer)
            SettingsLink(
              key: const Key('settings-developer-options'),
              icon: Icons.code,
              title: l.developerOptionsTitle,
              route: Routes.developerOptions,
            ),
        ],
      ),
    );
  }
}
