import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:workmanager/workmanager.dart';

import '../../../../core/database/open_database.dart';
import '../../../../core/di/notifications.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/di/session.dart';
import '../../domain/usecases/sync_engine.dart';

/// TR-SYN-04: the workmanager callback (every 15 min with a network
/// constraint). It runs in its own isolate: it opens the database, restores
/// the session and runs one sync.
@pragma('vm:entry-point')
void backgroundSyncDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    await runBackgroundSync();
    return true;
  });
}

/// No session controller in this isolate: the user is the cached profile.
final backgroundNotificationUser = notificationUserProvider.overrideWith(
  (ref) =>
      () async => (await ref.read(sessionStoreProvider).cachedMe())?.id,
);

/// One sync outside the UI, then the new notifications. Signed out (or no
/// consent): nothing to do.
Future<SyncRunResultCode> runBackgroundSync({
  ProviderContainer Function()? makeContainer,
}) async {
  WidgetsFlutterBinding.ensureInitialized();
  final container =
      makeContainer?.call() ??
      ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(await openAppDatabase()),
          // No UI here: a second 401 just ends this run.
          apiCredentialsProvider.overrideWith(
            (ref) => GatewayCredentials(
              ref.watch(authGatewayProvider),
              onUnauthorized: () async {},
            ),
          ),
          backgroundNotificationUser,
        ],
      );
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
