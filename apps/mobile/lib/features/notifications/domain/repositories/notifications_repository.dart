import '../entities/app_notification.dart';

/// The server's notifications and the cursor of the last one shown.
abstract interface class NotificationsRepository {
  /// Without [after] the server returns only the last 24 hours.
  Future<NotificationPage> fetch({String? after, required int limit});

  /// The cursor saved for [userId]; null for another user or none.
  Future<String?> cursor(String userId);

  Future<void> saveCursor(String userId, String cursor);

  Future<void> clearCursor();
}

/// Shows a notification on the phone.
abstract interface class LocalNotifier {
  /// [location] is the app route a tap opens.
  Future<void> show(AppNotification notification, {String? location});

  /// The route of the notification tap that started the app, if any.
  Future<String?> launchLocation();
}
