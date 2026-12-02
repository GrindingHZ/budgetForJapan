import '../../../../core/router/deep_links.dart';
import '../../../../core/router/routes.dart';
import '../entities/app_notification.dart';

/// The notification types of the contract.
abstract final class NotificationTypes {
  static const friendRequestReceived = 'friend_request_received';
  static const friendRequestAccepted = 'friend_request_accepted';
  static const joinRequest = 'join_request';
  static const joinApproved = 'join_approved';
  static const newPost = 'new_post';
  static const reaction = 'reaction';
  static const insightReady = 'insight_ready';
}

final _month = RegExp(r'^\d{4}-(0[1-9]|1[0-2])$');

/// The app route a tap on [n] opens, or null (the app just opens).
String? notificationLocation(AppNotification n) {
  final target = n.target;
  if (target == null) return null;
  final id = target.id?.trim() ?? '';
  return switch (target.type) {
    'post' when id.isNotEmpty => DeepLinks.post(id),
    'group' when id.isNotEmpty => DeepLinks.group(id),
    'friends' =>
      n.type == NotificationTypes.friendRequestAccepted
          ? DeepLinks.friends
          : DeepLinks.friendRequests,
    'insight' =>
      _month.hasMatch(id) ? Routes.insightMonth(id) : Routes.insights,
    _ => null,
  };
}
