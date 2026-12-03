import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/di/app_state.dart';
import '../../../../core/di/session.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../providers/app_version_provider.dart';
import '../providers/developer_options_provider.dart';
import '../widgets/settings_tiles.dart';
import '../../../../core/widgets/page_parts.dart';

/// Settings (spec 10.1 Settings list), as Coinbase's: plain rows under bold
/// section titles, Sign out near the end, the version (and user id) muted at
/// the bottom. The technical screens live in Developer options, shown once it
/// is turned on in About.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = context.colors;
    final tracking = ref.watch(trackingStatusProvider).value;
    final developer = ref.watch(developerOptionsProvider).value ?? false;
    final me = ref.watch(signedInProfileProvider).value;
    final version = ref.watch(appVersionProvider).value;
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
            title: l.paymentAppsTitle,
            route: Routes.paymentApps,
          ),
          SettingsLink(title: l.settingsMyAccounts, route: Routes.myAccounts),
          SettingsLink(title: l.settingsCategories, route: Routes.categories),
          SettingsHeader(
            l.settingsAccountSection,
            key: const Key('settings-account'),
          ),
          SettingsLink(title: l.settingsAccount, route: Routes.account),
          SettingsLink(
            title: l.settingsNotifications,
            route: Routes.notifications,
          ),
          SettingsLink(title: l.settingsPrivacy, route: Routes.privacy),
          SettingsHeader(l.settingsAbout, key: const Key('settings-about')),
          SettingsLink(
            key: const Key('settings-about-app'),
            title: l.settingsAboutApp,
            route: Routes.about,
          ),
          ListCell.navigation(
            title: l.settingsLicences,
            onTap: () =>
                showLicensePage(context: context, applicationName: l.appTitle),
          ),
          if (developer)
            SettingsLink(
              key: const Key('settings-developer-options'),
              title: l.developerOptionsTitle,
              route: Routes.developerOptions,
            ),
          if (me != null) ...[
            const SizedBox(height: AppSpace.s16),
            // Signing out keeps the phone's data: a plain row, not a red one.
            ListCell(
              key: const Key('settings-sign-out'),
              title: l.accountSignOut,
              onTap: () async {
                if (!await confirmSignOut(context)) return;
                await ref.read(signOutProvider)();
              },
            ),
          ],
          Padding(
            key: const Key('settings-footer'),
            padding: const EdgeInsets.fromLTRB(
              AppSpace.gutter,
              AppSpace.s24,
              AppSpace.gutter,
              0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (version != null)
                  Text(
                    l.settingsFooterVersion(version),
                    style: AppText.legal.copyWith(color: c.fgMuted),
                  ),
                if (me != null)
                  SelectableText(
                    l.settingsFooterUserId(me.id),
                    style: AppText.legal.copyWith(color: c.fgMuted),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
