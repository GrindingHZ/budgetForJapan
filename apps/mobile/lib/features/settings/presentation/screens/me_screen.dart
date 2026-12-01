import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/tokens.dart';

/// Me (ui-direction.md): Insights and Settings (spec 10.1 Settings list).
class MeScreen extends StatelessWidget {
  const MeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    Widget item(IconData icon, String title, String route, {Key? key}) =>
        ListTile(
          key: key,
          leading: Icon(icon),
          title: Text(title),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.push(route),
        );
    return Scaffold(
      appBar: AppBar(title: Text(l.meTitle)),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: BoLuiSpace.s),
        children: [
          item(Icons.insights_outlined, l.insights, Routes.insights),
          const Divider(),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              BoLuiSpace.m,
              BoLuiSpace.m,
              BoLuiSpace.m,
              BoLuiSpace.xs,
            ),
            child: Text(l.settingsTitle, style: BoLuiType.title),
          ),
          item(Icons.person_outline, l.settingsAccount, Routes.account),
          item(
            Icons.apps,
            l.paymentAppsTitle,
            Routes.paymentApps,
            key: const Key('me-payment-apps'),
          ),
          item(
            Icons.account_balance_wallet_outlined,
            l.settingsMyAccounts,
            Routes.myAccounts,
          ),
          item(
            Icons.category_outlined,
            l.settingsCategories,
            Routes.categories,
          ),
          item(
            Icons.notifications_outlined,
            l.settingsNotifications,
            Routes.notifications,
          ),
          item(Icons.sync, l.settingsSync, Routes.sync),
          item(
            Icons.list_alt,
            l.notificationLogTitle,
            Routes.notificationLog,
            key: const Key('me-notification-log'),
          ),
          item(
            Icons.build_outlined,
            l.troubleshootingTitle,
            Routes.troubleshooting,
            key: const Key('me-troubleshooting'),
          ),
          item(Icons.system_update_outlined, l.settingsUpdates, Routes.updates),
          item(Icons.privacy_tip_outlined, l.settingsPrivacy, Routes.privacy),
          item(Icons.info_outline, l.settingsAbout, Routes.about),
        ],
      ),
    );
  }
}
