import '../../../../core/l10n/l10n.dart';
import '../../domain/entities/app_notification.dart';
import '../../domain/rules/notification_routing.dart';

/// The title and body shown on the phone. The title comes from the type; the
/// body is the server's line (it holds the names, amount and shop, spec 7.5),
/// or a generic line for the type when the server sent none.
({String title, String body}) notificationTexts(
  AppNotification n,
  AppLocalizations l,
) {
  final (title, fallback) = switch (n.type) {
    NotificationTypes.friendRequestReceived => (
      l.notifTitleFriendRequestReceived,
      l.notifBodyFriendRequestReceived,
    ),
    NotificationTypes.friendRequestAccepted => (
      l.notifTitleFriendRequestAccepted,
      l.notifBodyFriendRequestAccepted,
    ),
    NotificationTypes.joinRequest => (
      l.notifTitleJoinRequest,
      l.notifBodyJoinRequest,
    ),
    NotificationTypes.joinApproved => (
      l.notifTitleJoinApproved,
      l.notifBodyJoinApproved,
    ),
    NotificationTypes.newPost => (l.notifTitleNewPost, l.notifBodyNewPost),
    NotificationTypes.reaction => (l.notifTitleReaction, l.notifBodyReaction),
    NotificationTypes.insightReady => (
      l.notifTitleInsightReady,
      l.notifBodyInsightReady,
    ),
    _ => (n.title.trim().isEmpty ? l.appTitle : n.title.trim(), ''),
  };
  final body = n.body.trim();
  return (title: title, body: body.isEmpty ? fallback : body);
}

/// A stable Android notification id for a server id (FNV-1a, 31 bits), so the
/// same notification shown again replaces the first one instead of stacking.
int notificationId(String id) {
  var h = 0x811c9dc5;
  for (final c in id.codeUnits) {
    h = ((h ^ c) * 0x01000193) & 0xffffffff;
  }
  return h & 0x7fffffff;
}
