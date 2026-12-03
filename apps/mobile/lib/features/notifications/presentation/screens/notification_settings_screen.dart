import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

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

/// Settings → Notifications: one switch per event (BR-PSH-01).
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
          LargeTitle(
            l.settingsNotifications,
            body: settings.value == null ? null : l.notifIntro,
          ),
          ...switch (settings) {
            AsyncData(value: final s?) => [
              const SizedBox(height: AppSpace.s16),
              for (final e in NotificationEvent.values)
                ListCell.toggle(
                  key: Key('notif-${e.wireName}'),
                  title: notificationEventTexts(l, e).$1,
                  description: notificationEventTexts(l, e).$2,
                  value: s.isOn(e),
                  onChanged: (on) => toggle(e, on),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.gutter,
                  AppSpace.s16,
                  AppSpace.gutter,
                  0,
                ),
                child: Text(
                  l.notifTrackingNote,
                  style: AppText.legal.copyWith(color: c.fgMuted),
                ),
              ),
            ],
            AsyncData() => [
              EmptyState(
                key: const Key('notif-signed-out'),
                icon: PhosphorIconsRegular.bellSlash,
                title: l.notifSignedOut,
                actionLabel: l.accountSignIn,
                onAction: () => context.pushOnce(Routes.signIn),
              ),
            ],
            AsyncError() => [
              EmptyState(
                key: const Key('notif-error'),
                icon: PhosphorIconsRegular.warningCircle,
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
