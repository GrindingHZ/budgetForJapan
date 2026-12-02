import '../../domain/entities/app_notification.dart';

/// Schemas NotificationListDto / NotificationDto / NotificationTargetDto.
abstract final class AppNotificationDto {
  static const listSchema = 'NotificationListDto';
  static const itemSchema = 'NotificationDto';
  static const targetSchema = 'NotificationTargetDto';

  static const listFields = ['items', 'nextCursor'];
  static const itemFields = [
    'id',
    'type',
    'title',
    'body',
    'target',
    'createdAt',
  ];
  static const targetFields = ['type', 'id'];

  static NotificationPage page(Map<String, Object?> j) => NotificationPage([
    for (final i in (j['items'] as List? ?? const []).cast<Map>())
      item(i.cast()),
  ], j['nextCursor'] as String?);

  static AppNotification item(Map<String, Object?> j) {
    final t = (j['target'] as Map?)?.cast<String, Object?>();
    return AppNotification(
      id: j['id']! as String,
      type: j['type']! as String,
      title: j['title'] as String? ?? '',
      body: j['body'] as String? ?? '',
      createdAt: DateTime.parse(j['createdAt']! as String),
      target: t == null
          ? null
          : NotificationTarget(t['type']! as String, t['id']?.toString()),
    );
  }
}
