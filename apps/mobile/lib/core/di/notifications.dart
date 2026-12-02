import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/presentation/providers/session_controller.dart';
import '../../features/notifications/data/datasources/remote/notifications_remote.dart';
import '../../features/notifications/data/repositories/notifications_repository_impl.dart';
import '../../features/notifications/data/services/notification_taps.dart';
import '../../features/notifications/data/services/plugin_local_notifier.dart';
import '../../features/notifications/domain/repositories/notifications_repository.dart';
import '../../features/notifications/domain/usecases/notification_poller.dart';
import '../network/api_client.dart';
import 'providers.dart';
import 'session.dart';

/// Composition root of the server notifications shown on the phone.

final notificationsRepositoryProvider = Provider<NotificationsRepository>(
  (ref) => NotificationsRepositoryImpl(
    NotificationsRemote(ref.watch(apiDioProvider)),
    ref.watch(prefsProvider),
  ),
);

final localNotifierProvider = Provider<LocalNotifier>(
  (ref) => PluginLocalNotifier(onTap: ref.watch(notificationTapsProvider).open),
);

/// The user whose notifications are fetched: signed in with consent, or
/// null. The background isolate overrides it (no session controller there).
final notificationUserProvider = Provider<Future<String?> Function()>(
  (ref) =>
      () async => ref.read(onlineFeaturesEnabledProvider)
      ? ref.read(sessionControllerProvider).me?.id
      : null,
);

final notificationPollerProvider = Provider<NotificationPoller>(
  (ref) => NotificationPoller(
    repository: ref.watch(notificationsRepositoryProvider),
    notifier: ref.watch(localNotifierProvider),
    userId: ref.watch(notificationUserProvider),
  ),
);

/// Starts tap handling and hands the tap that started the app, if any, to
/// the UI (NotificationTapListener).
Future<void> deliverLaunchTap(ProviderContainer container) async {
  final launch = await container.read(localNotifierProvider).launchLocation();
  if (launch != null) container.read(notificationTapsProvider).open(launch);
}
