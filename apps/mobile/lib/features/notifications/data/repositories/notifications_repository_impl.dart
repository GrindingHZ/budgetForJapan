import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/app_notification.dart';
import '../../domain/repositories/notifications_repository.dart';
import '../datasources/remote/notifications_remote.dart';

class NotificationsRepositoryImpl implements NotificationsRepository {
  NotificationsRepositoryImpl(this._remote, this._prefs);

  static const cursorKey = 'notifications_cursor';
  static const userKey = 'notifications_cursor_user';
  static const shownKey = 'notifications_shown';

  /// More than a day of notifications; the oldest ids are forgotten first.
  static const maxShown = 500;

  final NotificationsRemote _remote;
  final SharedPreferencesAsync _prefs;

  @override
  Future<NotificationPage> fetch({String? after, required int limit}) =>
      _remote.list(after: after, limit: limit);

  @override
  Future<String?> cursor(String userId) async {
    if (await _prefs.getString(userKey) != userId) return null;
    return _prefs.getString(cursorKey);
  }

  @override
  Future<void> saveCursor(String userId, String cursor) async {
    await _prefs.setString(userKey, userId);
    await _prefs.setString(cursorKey, cursor);
  }

  @override
  Future<void> clearCursor() async {
    await _prefs.remove(userKey);
    await _prefs.remove(cursorKey);
  }

  @override
  Future<Set<String>> shownIds() async =>
      (await _prefs.getStringList(shownKey) ?? const <String>[]).toSet();

  @override
  Future<void> markShown(String id) async {
    final ids = [...?await _prefs.getStringList(shownKey)]
      ..remove(id)
      ..add(id);
    final from = ids.length > maxShown ? ids.length - maxShown : 0;
    await _prefs.setStringList(shownKey, ids.sublist(from));
  }
}
