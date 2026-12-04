import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/session.dart';
import '../../../../core/network/api_client.dart';
import '../../data/datasources/remote/notification_settings_remote.dart';
import '../../domain/entities/notification_settings.dart';
import '../../domain/repositories/notification_settings_repository.dart';

final notificationSettingsRepositoryProvider =
    Provider<NotificationSettingsRepository>(
      (ref) => NotificationSettingsRemote(ref.watch(apiDioProvider)),
    );

/// Settings → Notifications (BR-PSH-01): one toggle per event. A toggle
/// changes at once (optimistic) and goes back when the server refuses it.
class NotificationSettingsController
    extends AsyncNotifier<NotificationSettings?> {
  @override
  Future<NotificationSettings?> build() async {
    ref.watch(accountDataGenerationProvider);
    if (!ref.watch(onlineFeaturesEnabledProvider)) return null;
    return ref.read(notificationSettingsRepositoryProvider).get();
  }

  /// Sets [event] to [on]. Returns false (and rolls the toggle back) when the
  /// server did not save it.
  Future<bool> toggle(NotificationEvent event, bool on) async {
    final current = state.value;
    if (current == null || current.isOn(event) == on) return true;
    state = AsyncData(current.withEvent(event, on));
    try {
      await ref.read(notificationSettingsRepositoryProvider).update({
        event: on,
      });
      // The optimistic value stays: a newer toggle may be on its way, and the
      // answer to this one would undo it.
      return true;
    } catch (_) {
      // Roll back only this toggle; others the user changed meanwhile stay.
      final now = state.value ?? current;
      state = AsyncData(now.withEvent(event, !on));
      return false;
    }
  }
}

final notificationSettingsProvider =
    AsyncNotifierProvider<
      NotificationSettingsController,
      NotificationSettings?
    >(NotificationSettingsController.new);
