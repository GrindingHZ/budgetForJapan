import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/router/push_once.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/tokens.dart';
import '../../domain/entities/notification_settings.dart';
import '../providers/notification_settings_controller.dart';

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
    final c = BoLuiColors.of(context);
    final settings = ref.watch(notificationSettingsProvider);
    Widget note(String text, {Key? key}) => Padding(
      padding: const EdgeInsets.fromLTRB(
        BoLuiSpace.m,
        BoLuiSpace.s,
        BoLuiSpace.m,
        BoLuiSpace.s,
      ),
      child: Text(
        text,
        key: key,
        style: BoLuiType.caption.copyWith(color: c.muted),
      ),
    );

    Future<void> toggle(NotificationEvent e, bool on) async {
      final messenger = ScaffoldMessenger.of(context);
      final ok = await ref
          .read(notificationSettingsProvider.notifier)
          .toggle(e, on);
      if (!ok) {
        messenger.showSnackBar(SnackBar(content: Text(l.notifSaveFailed)));
      }
    }

    return Scaffold(
      appBar: AppBar(title: Text(l.settingsNotifications)),
      body: settings.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => ListView(
          children: [
            note(l.notifLoadFailed, key: const Key('notif-error')),
            Center(
              child: TextButton(
                onPressed: () => ref.invalidate(notificationSettingsProvider),
                child: Text(l.updateTryAgain),
              ),
            ),
          ],
        ),
        data: (s) => s == null
            ? ListView(
                padding: const EdgeInsets.all(BoLuiSpace.m),
                children: [
                  Text(
                    l.notifSignedOut,
                    key: const Key('notif-signed-out'),
                    style: BoLuiType.body.copyWith(color: c.muted),
                  ),
                  const SizedBox(height: BoLuiSpace.m),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: FilledButton(
                      onPressed: () => context.pushOnce(Routes.signIn),
                      child: Text(l.accountSignIn),
                    ),
                  ),
                ],
              )
            : ListView(
                children: [
                  note(l.notifIntro),
                  for (final e in NotificationEvent.values)
                    SwitchListTile(
                      key: Key('notif-${e.wireName}'),
                      value: s.isOn(e),
                      title: Text(notificationEventTexts(l, e).$1),
                      subtitle: Text(notificationEventTexts(l, e).$2),
                      onChanged: (on) => toggle(e, on),
                    ),
                  const Divider(),
                  note(l.notifTrackingNote),
                ],
              ),
      ),
    );
  }
}
