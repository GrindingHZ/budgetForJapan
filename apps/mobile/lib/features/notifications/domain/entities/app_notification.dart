/// One notification of GET /v1/me/notifications.
class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.createdAt,
    this.target,
  });

  final String id;
  final String type;
  final String title;
  final String body;
  final DateTime createdAt;
  final NotificationTarget? target;
}

/// What a tap opens: [type] is post | group | friends | insight.
class NotificationTarget {
  const NotificationTarget(this.type, [this.id]);

  final String type;
  final String? id;
}

/// One page, oldest first. [nextCursor] is the `after` of the next call.
class NotificationPage {
  const NotificationPage(this.items, this.nextCursor);

  final List<AppNotification> items;
  final String? nextCursor;
}
