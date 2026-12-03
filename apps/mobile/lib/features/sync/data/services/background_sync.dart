import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/background.dart';
import '../../../../core/di/notifications.dart';
import '../../../../core/di/session.dart';
import '../../domain/usecases/sync_engine.dart';

/// No session controller in this isolate: the user is the cached profile.
final backgroundNotificationUser = notificationUserProvider.overrideWith(
  (ref) =>
      () async => (await ref.read(sessionStoreProvider).cachedMe())?.id,
);

/// TR-SYN-04: the periodic task (every 15 min with a network constraint, see
/// lib/background_main.dart). One sync outside the UI, then the new
/// notifications. Signed out (or no consent): nothing to do.
Future<SyncRunResultCode> runBackgroundSync({
  ProviderContainer Function()? makeContainer,
}) async {
  WidgetsFlutterBinding.ensureInitialized();
  final container =
      makeContainer?.call() ??
      await backgroundContainer(overrides: [backgroundNotificationUser]);
  try {
    if (!await container.read(sessionStoreProvider).signedIn()) {
      return SyncRunResultCode.signedOut;
    }
    if (await container.read(authGatewayProvider).restore() == null) {
      return SyncRunResultCode.signedOut;
    }
    final report = await container.read(syncEngineProvider).run();
    if (report.outcome == SyncOutcome.ok) {
      await container.read(notificationPollerProvider).run();
    }
    return SyncRunResultCode.values.byName(report.outcome.name);
  } catch (_) {
    return SyncRunResultCode.failed;
  } finally {
    container.dispose();
  }
}

enum SyncRunResultCode { ok, retryLater, blocked, failed, signedOut }
