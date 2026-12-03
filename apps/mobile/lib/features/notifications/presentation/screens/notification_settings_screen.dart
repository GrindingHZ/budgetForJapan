import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/router/push_once.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../domain/entities/notification_settings.dart';
import '../providers/notification_settings_controller.dart';
import '../../../../core/widgets/page_parts.dart';

/// The title and hint of each toggle (spec 7.5 events).
(String, String) notificationEventTexts(
  AppLocalizations l,
  NotificationEvent e,
) => switch (e) {
  NotificationEvent.friendRequestReceived => (
    l.notifFriendRequestReceived,
    l.notifFriendRequestReceivedHint,
  ),
  NotificationEvent.friendRequestAccepted => (
    l.notifFriendRequestAccepted,
    l.notifFriendRequestAcceptedHint,
  ),
  NotificationEvent.joinRequest => (l.notifJoinRequest, l.notifJoinRequestHint),
  NotificationEvent.joinApproved => (
    l.notifJoinApproved,
    l.notifJoinApprovedHint,
  ),
  NotificationEvent.newPost => (l.notifNewPost, l.notifNewPostHint),
  NotificationEvent.reaction => (l.notifReaction, l.notifReactionHint),
  NotificationEvent.insightReady => (
    l.notifInsightReady,
    l.notifInsightReadyHint,
  ),
};

/// The events under each section title, in the order people think of them.
List<(String, List<NotificationEvent>)> _sections(AppLocalizations l) => [
  (
    l.socialFriends,
    [
      NotificationEvent.friendRequestReceived,
      NotificationEvent.friendRequestAccepted,
    ],
  ),
  (
    l.socialGroups,
    [NotificationEvent.joinRequest, NotificationEvent.joinApproved],
  ),
  (
    l.notifPostsSection,
    [NotificationEvent.newPost, NotificationEvent.reaction],
  ),
  (l.insights, [NotificationEvent.insightReady]),
];

/// Settings → Notifications (BR-PSH-01), as Coinbase's: each event a row
/// with its muted hint and an inline switch, grouped under bold titles. The
/// phone's own tracking alert is listed too, always on.
class NotificationSettingsScreen extends ConsumerWidget {
  const NotificationSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = context.colors;
    final settings = ref.watch(notificationSettingsProvider);

    Future<void> toggle(NotificationEvent e, bool on) async {
      final ok = await ref
          .read(notificationSettingsProvider.notifier)
          .toggle(e, on);
      if (!ok && context.mounted) {
        showToast(context, l.notifSaveFailed, error: true);
      }
    }

    return Scaffold(
      appBar: const AppTopBar(),
      body: ListView(
        padding: const EdgeInsets.only(bottom: AppSpace.s40),
        children: [
          LargeTitle(l.settingsNotifications),
          ...switch (settings) {
            AsyncData(value: final s?) => [
              for (final (title, events) in _sections(l)) ...[
                SectionHeader(title: title),
                for (final e in events)
                  ListCell.toggle(
                    key: Key('notif-${e.wireName}'),
                    title: notificationEventTexts(l, e).$1,
                    description: notificationEventTexts(l, e).$2,
                    value: s.isOn(e),
                    onChanged: (on) => toggle(e, on),
                  ),
              ],
              SectionHeader(title: l.tsTrackingSection),
              ListCell(
                key: const Key('notif-tracking'),
                title: l.notifTrackingStopped,
                description: l.notifTrackingStoppedHint,
                end: Text(
                  l.notifAlwaysOn,
                  style: AppText.label2.copyWith(color: c.fgMuted),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.gutter,
                  AppSpace.s24,
                  AppSpace.gutter,
                  0,
                ),
                child: Text(
                  l.notifIntro,
                  style: AppText.legal.copyWith(color: c.fgMuted),
                ),
              ),
            ],
            AsyncData() => [
              EmptyState(
                key: const Key('notif-signed-out'),
                illustration: BoLuiIllustration.pushOptIn,
                title: l.notifSignedOut,
                actionLabel: l.accountSignIn,
                onAction: () => context.pushOnce(Routes.signIn),
              ),
            ],
            AsyncError() => [
              EmptyState(
                key: const Key('notif-error'),
                illustration: BoLuiIllustration.error,
                title: l.notifLoadFailed,
                actionLabel: l.updateTryAgain,
                onAction: () => ref.invalidate(notificationSettingsProvider),
              ),
            ],
            _ => [
              const SizedBox(height: AppSpace.s16),
              for (var i = 0; i < 4; i++) const SkeletonListCell(),
            ],
          },
        ],
      ),
    );
  }
}
