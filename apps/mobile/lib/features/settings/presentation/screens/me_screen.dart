import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/di/session.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../providers/me_providers.dart';
import '../widgets/settings_tiles.dart';
import '../../../../core/widgets/page_parts.dart';

/// Me (ui-direction.md): the profile hub. Who is signed in and a few numbers,
/// then what people come here for, by weight: Insights, Settings, then the
/// rest. Friends and groups open from the numbers and the Social tab.
class MeScreen extends ConsumerWidget {
  const MeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final profile = ref.watch(signedInProfileProvider);
    final me = profile.value;
    return Scaffold(
      body: ListView(
        padding: EdgeInsets.only(
          top: MediaQuery.paddingOf(context).top + AppSpace.s16,
          bottom: AppSpace.s32,
        ),
        children: [
          if (profile.isLoading)
            const SkeletonListCell()
          else
            _ProfileHeader(name: me?.displayName, username: me?.username),
          const _Stats(),
          const SizedBox(height: AppSpace.s16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
            child: PromoCard(
              key: const Key('me-insights'),
              title: l.insights,
              body: l.meInsightsCardBody,
              actionLabel: l.meInsightsAction,
              illustration: BoLuiIllustration.insight,
              onAction: () => context.push(Routes.insights),
            ),
          ),
          const SizedBox(height: AppSpace.s16),
          SettingsLink(
            key: const Key('me-settings'),
            icon: PhosphorIconsRegular.gear,
            title: l.settingsTitle,
            description: l.meSettingsBody,
            route: Routes.settings,
          ),
          SettingsLink(
            key: const Key('me-privacy'),
            icon: PhosphorIconsRegular.shieldCheck,
            title: l.settingsPrivacy,
            route: Routes.privacy,
          ),
          SettingsLink(
            key: const Key('me-about'),
            icon: PhosphorIconsRegular.info,
            title: l.settingsAboutApp,
            route: Routes.about,
          ),
          if (me != null)
            // Signing out keeps the phone's data: a plain row, not a red one.
            ListCell(
              key: const Key('me-sign-out'),
              media: const IconCircle(PhosphorIconsRegular.signOut),
              title: l.accountSignOut,
              onTap: () async {
                if (!await confirmSignOut(context)) return;
                await ref.read(signOutProvider)();
              },
            ),
        ],
      ),
    );
  }
}

/// Avatar, display name and @username; opens Account. Signed out: Sign in.
class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.name, required this.username});

  final String? name;
  final String? username;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    final signedIn = name != null;
    final row = Row(
      children: [
        ProfileAvatar(name: name),
        const SizedBox(width: AppSpace.s16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name ?? l.meSignedOut,
                style: AppText.title2.copyWith(color: c.fg),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: AppSpace.s2),
              Text(
                signedIn ? '@${username ?? ''}' : l.meSignedOutBody,
                style: AppText.body.copyWith(color: c.fgMuted),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        if (signedIn)
          Icon(
            PhosphorIconsRegular.caretRight,
            size: AppSize.iconS + 4,
            color: c.fgMuted,
          ),
      ],
    );
    const padding = EdgeInsets.fromLTRB(
      AppSpace.gutter,
      AppSpace.s8,
      AppSpace.gutter,
      AppSpace.s16,
    );
    if (!signedIn) {
      return Padding(
        key: const Key('me-profile'),
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            row,
            const SizedBox(height: AppSpace.s16),
            PrimaryButton(
              key: const Key('me-sign-in'),
              label: l.accountSignIn,
              onPressed: () => context.push(Routes.signIn),
            ),
          ],
        ),
      );
    }
    return Semantics(
      button: true,
      child: InkWell(
        key: const Key('me-profile'),
        onTap: () => context.push(Routes.account),
        child: Padding(padding: padding, child: row),
      ),
    );
  }
}

/// Payments this month, friends and groups; each opens its screen.
class _Stats extends ConsumerWidget {
  const _Stats();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final payments = ref.watch(mePaymentsThisMonthProvider).value;
    final online = ref.watch(onlineFeaturesEnabledProvider);
    final friends = ref.watch(meFriendsCountProvider).value;
    final groups = ref.watch(meGroupsCountProvider);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
      child: AppCard(
        style: AppCardStyle.filled,
        padding: EdgeInsets.zero,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Stat(
                key: const Key('me-stat-payments'),
                value: payments,
                label: l.meStatPayments,
                onTap: () => context.go(Routes.activity),
              ),
              if (online) ...[
                const _StatDivider(),
                _Stat(
                  key: const Key('me-stat-friends'),
                  value: friends,
                  label: l.socialFriends,
                  onTap: () => context.go(Routes.socialTab('friends')),
                ),
                const _StatDivider(),
                _Stat(
                  key: const Key('me-stat-groups'),
                  value: groups,
                  label: l.socialGroups,
                  onTap: () => context.go(Routes.socialTab('groups')),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    super.key,
    required this.value,
    required this.label,
    required this.onTap,
  });

  final int? value;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.s12,
            vertical: AppSpace.s16,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value?.toString() ?? '–',
                style: AppText.money(AppText.title2).copyWith(color: c.fg),
              ),
              const SizedBox(height: AppSpace.s2),
              Text(
                label,
                maxLines: 2,
                style: AppText.label2.copyWith(color: c.fgMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatDivider extends StatelessWidget {
  const _StatDivider();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpace.s16),
    child: VerticalDivider(width: 1, thickness: 1, color: context.colors.line),
  );
}
