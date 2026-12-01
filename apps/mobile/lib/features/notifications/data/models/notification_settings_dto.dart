import '../../domain/entities/notification_settings.dart';

/// Schemas NotificationSettingsDto / UpdateNotificationSettingsDto.
abstract final class NotificationSettingsDto {
  static const schema = 'NotificationSettingsDto';
  static const updateSchema = 'UpdateNotificationSettingsDto';

  static List<String> get fields => [
    for (final e in PushEvent.values) e.wireName,
  ];

  /// A missing field is on (BR-PSH-01 default).
  static NotificationSettings parse(Map<String, Object?> j) =>
      NotificationSettings({
        for (final e in PushEvent.values) e: j[e.wireName] != false,
      });

  static Map<String, Object?> patch(Map<PushEvent, bool> changes) => {
    for (final c in changes.entries) c.key.wireName: c.value,
  };
}
