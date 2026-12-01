import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:workmanager/workmanager.dart';

import '../../../../core/database/open_database.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/di/session.dart';
import 'platform_services.dart';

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

/// FCM data message `{type: "sync"}` while the app is in the background.
@pragma('vm:entry-point')
Future<void> fcmBackgroundHandler(RemoteMessage message) async {
  if (isSyncMessage(message.data)) await runBackgroundSync();
}

/// One sync outside the UI. Signed out (or no consent): nothing to do.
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
    return SyncRunResultCode.values.byName(report.outcome.name);
  } catch (_) {
    return SyncRunResultCode.failed;
  } finally {
    container.dispose();
  }
}

enum SyncRunResultCode { ok, retryLater, blocked, failed, signedOut }
