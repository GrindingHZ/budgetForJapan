import 'dart:async';

import 'package:bolui/core/error/failure.dart';
import 'package:bolui/features/notifications/domain/entities/notification_settings.dart';
import 'package:bolui/features/notifications/domain/repositories/notification_settings_repository.dart';

class FakeNotificationSettingsRepository
    implements NotificationSettingsRepository {
  NotificationSettings stored = NotificationSettings.allOn();
  final patches = <Map<PushEvent, bool>>[];

  /// When true, [update] fails with a network error.
  bool failUpdates = false;

  /// When set, [update] waits for it.
  Completer<void>? gate;

  @override
  Future<NotificationSettings> get() async => stored;

  @override
  Future<NotificationSettings> update(Map<PushEvent, bool> changes) async {
    patches.add(changes);
    await gate?.future;
    if (failUpdates) throw const NetworkFailure('offline');
    for (final c in changes.entries) {
      stored = stored.withEvent(c.key, c.value);
    }
    return stored;
  }
}
