import 'dart:async';

import 'package:bolui/core/error/failure.dart';
import 'package:bolui/features/notifications/data/datasources/remote/notifications_remote.dart';
import 'package:bolui/features/notifications/data/repositories/notifications_repository_impl.dart';
import 'package:bolui/features/notifications/domain/entities/app_notification.dart';
import 'package:bolui/features/notifications/domain/entities/notification_settings.dart';
import 'package:bolui/features/notifications/domain/repositories/notification_settings_repository.dart';
import 'package:bolui/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/http_spy.dart';

class FakeNotificationSettingsRepository
    implements NotificationSettingsRepository {
  NotificationSettings stored = NotificationSettings.allOn();
  final patches = <Map<NotificationEvent, bool>>[];

  /// When true, [update] fails with a network error.
  bool failUpdates = false;

  /// When set, [update] waits for it.
  Completer<void>? gate;

  @override
  Future<NotificationSettings> get() async => stored;

  @override
  Future<NotificationSettings> update(
    Map<NotificationEvent, bool> changes,
  ) async {
    patches.add(changes);
    await gate?.future;
    if (failUpdates) throw const NetworkFailure('offline');
    for (final c in changes.entries) {
      stored = stored.withEvent(c.key, c.value);
    }
    return stored;
  }
}

class ShownNotification {
  ShownNotification(this.notification, this.location, this.storedCursor);

  final AppNotification notification;
  final String? location;

  /// The cursor saved when it was shown.
  final String? storedCursor;
}

class FakeLocalNotifier implements LocalNotifier {
  FakeLocalNotifier({this.prefs, this.launch});

  final SharedPreferencesAsync? prefs;
  String? launch;
  final shown = <ShownNotification>[];

  /// Throws on this show (1-based), as a crash between show and save.
  int? failAt;

  @override
  Future<void> show(AppNotification n, {String? location}) async {
    if (failAt == shown.length + 1) throw StateError('crash');
    shown.add(
      ShownNotification(
        n,
        location,
        await prefs?.getString(NotificationsRepositoryImpl.cursorKey),
      ),
    );
  }

  @override
  Future<String?> launchLocation() async => launch;
}

/// GET /v1/me/notifications over [count] items `n1…`: the cursor is the
/// number of the last item returned, null for an empty page.
class FakeNotificationServer {
  FakeNotificationServer(this.count);

  int count;
  final spy = HttpSpy();
  final afters = <String?>[];

  Object? answer(SpiedRequest r) {
    final after = r.query['after'] as String?;
    afters.add(after);
    final limit = r.query['limit'] as int;
    final from = after == null ? 0 : int.parse(after);
    final to = (from + limit).clamp(from, count);
    return {
      'items': [
        for (var i = from + 1; i <= to; i++)
          {
            'id': 'n$i',
            'type': 'new_post',
            'title': 'BoLui',
            'body': 'Mei Ling shared a payment',
            'target': {'type': 'post', 'id': 'p$i'},
            'createdAt': '2026-11-30T04:00:00.000Z',
          },
      ],
      'nextCursor': to > from ? '$to' : null,
    };
  }

  NotificationsRemote remote() {
    spy.respond = (r) async => answer(r);
    return NotificationsRemote(spy.dio());
  }
}
