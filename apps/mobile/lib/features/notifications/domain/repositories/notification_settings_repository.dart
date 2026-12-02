import '../entities/notification_settings.dart';

/// GET/PATCH /v1/me/notification-settings (BR-PSH-01). Throws a `Failure`.
abstract interface class NotificationSettingsRepository {
  Future<NotificationSettings> get();

  /// Sends only the changed toggles; returns the stored settings.
  Future<NotificationSettings> update(Map<NotificationEvent, bool> changes);
}
