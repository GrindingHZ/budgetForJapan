import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../dev/dev_only.dart';
import '../../features/auth/data/datasources/remote/account_remote.dart';
import '../../features/auth/data/gateways/clerk_auth_gateway.dart';
import '../../features/auth/data/gateways/session_auth_gateway.dart';
import '../../features/auth/data/repositories/account_repository_impl.dart';
import '../../features/auth/data/repositories/prefs_session_store.dart';
import '../../features/auth/domain/repositories/account_repository.dart';
import '../../features/auth/domain/repositories/auth_gateway.dart';
import '../../features/auth/domain/repositories/session_repositories.dart';
import '../../features/auth/presentation/providers/session_controller.dart';
import '../../features/sync/data/datasources/local/sync_local_store.dart';
import '../../features/sync/data/datasources/remote/sync_remote.dart';
import '../../features/sync/data/services/background_sync.dart';
import '../../features/sync/data/services/platform_services.dart';
import '../../features/sync/data/services/sync_coordinator.dart';
import '../../features/sync/domain/entities/sync_models.dart';
import '../../features/sync/domain/repositories/sync_repositories.dart';
import '../../features/sync/domain/usecases/sync_engine.dart';
import '../../features/sync/domain/usecases/sync_scheduler.dart';
import '../config/env.dart';
import '../network/api_client.dart';
import '../network/connectivity_watcher.dart';
import '../push/push_inbox.dart';
import 'providers.dart';

/// Composition root of accounts (features/auth) and sync (features/sync).
/// Other features read [onlineFeaturesEnabledProvider] to gate online work
/// (BR-ACC-01: signed in with consent).

// ------------------------------------------------------------------ auth

final sessionStoreProvider = Provider<SessionStore>(
  (ref) => PrefsSessionStore(ref.watch(prefsProvider)),
);

final Provider<AccountRemote> accountRemoteProvider = Provider<AccountRemote>(
  (ref) => AccountRemote(ref.watch(apiDioProvider)),
);

final accountRepositoryProvider = Provider<AccountRepository>(
  (ref) => AccountRepositoryImpl(ref.watch(accountRemoteProvider)),
);

/// TR-AUT-01: Clerk (Google, email code).
final clerkGatewayProvider = Provider<AuthGateway>(
  (ref) => ClerkAuthGateway(publishableKey: Env.clerkPublishableKey),
);

/// TR-AUT-02: the dev gateway exists only in dev builds (compile-time const).
final Provider<AuthGateway?> devGatewayProvider = Provider<AuthGateway?>((ref) {
  if (Env.isDevBuild) {
    return devAuthGatewayFactory(
      prefs: ref.watch(prefsProvider),
      // Read lazily: the API dio reads the credentials, which hold this
      // gateway, so watching the dio here would be a dependency cycle.
      listUsers: () => ref.read(accountRemoteProvider).devUsers(),
    );
  }
  return null;
});

/// The app's [AuthGateway] (Clerk + dev in dev builds).
final Provider<AuthGateway> authGatewayProvider = Provider<AuthGateway>(
  (ref) => SessionAuthGateway(
    clerk: ref.watch(clerkGatewayProvider),
    dev: ref.watch(devGatewayProvider),
    store: ref.watch(sessionStoreProvider),
  ),
);

/// The network layer's view of the session (core/network/interceptors.dart).
final Provider<ApiCredentials> apiCredentialsProvider =
    Provider<ApiCredentials>(
      (ref) => GatewayCredentials(
        ref.watch(authGatewayProvider),
        onUnauthorized: () =>
            ref.read(sessionControllerProvider.notifier).onUnauthorized(),
      ),
    );

class GatewayCredentials implements ApiCredentials {
  GatewayCredentials(
    this._gateway, {
    required Future<void> Function() onUnauthorized,
  }) : _onUnauthorized = onUnauthorized;

  final AuthGateway _gateway;
  final Future<void> Function() _onUnauthorized;

  @override
  Future<String?> bearerToken({bool forceRefresh = false}) =>
      _gateway.sessionToken(forceRefresh: forceRefresh);

  @override
  String? get devUser => _gateway.devUser;

  @override
  Future<void> onUnauthorized() => _onUnauthorized();
}

/// BR-ACC-01 / BR-PRV-01: online features run only signed in with consent.
final onlineFeaturesEnabledProvider = Provider<bool>(
  (ref) => ref.watch(sessionControllerProvider).isOnline,
);

// ------------------------------------------------------------------ sync

final syncStoreProvider = Provider<SyncStore>(
  (ref) => DriftSyncStore(
    ref.watch(databaseProvider),
    clock: ref.watch(clockProvider),
    ids: ref.watch(idGeneratorProvider),
  ),
);

final localAccountDataProvider = Provider<LocalAccountData>(
  (ref) => DriftLocalAccountData(
    ref.watch(databaseProvider),
    clock: ref.watch(clockProvider),
    ids: ref.watch(idGeneratorProvider),
  ),
);

final syncApiProvider = Provider<SyncApi>(
  (ref) => SyncRemote(ref.watch(apiDioProvider)),
);

final syncEngineProvider = Provider<SyncEngine>(
  (ref) => SyncEngine(
    api: ref.watch(syncApiProvider),
    store: ref.watch(syncStoreProvider),
    clock: ref.watch(clockProvider),
  ),
);

final syncSchedulerProvider = Provider<SyncScheduler>((ref) {
  final engine = ref.watch(syncEngineProvider);
  final s = SyncScheduler(
    run: () async {
      // TR-NET-08: no sync while the server asks for an update.
      if (ref.read(upgradeRequiredProvider)) {
        return const SyncReport(SyncOutcome.blocked);
      }
      return engine.run();
    },
    clock: ref.watch(clockProvider),
  );
  ref.onDispose(s.dispose);
  return s;
});

final backgroundSyncProvider = Provider<BackgroundSync>(
  (ref) => WorkmanagerBackgroundSync(backgroundSyncDispatcher),
);

final pushMessagingProvider = Provider<PushMessaging>(
  (ref) => Env.fcmEnabled
      ? FcmPushMessaging(
          backgroundHandler: fcmBackgroundHandler,
          inbox: ref.watch(pushInboxProvider),
        )
      : const NoPushMessaging(),
);

final connectivityWatcherProvider = Provider<ConnectivityWatcher>(
  (ref) => ConnectivityWatcher(),
);

/// Resumes of the app (a test overrides it with an empty stream).
final appResumesProvider = Provider<Stream<void> Function()?>(
  (ref) => appResumes,
);

final syncCoordinatorProvider = Provider<SyncCoordinator>((ref) {
  final c = SyncCoordinator(
    scheduler: ref.watch(syncSchedulerProvider),
    api: ref.watch(syncApiProvider),
    store: ref.watch(syncStoreProvider),
    appVersion: ref.watch(appVersionCodeProvider),
    connectivity: ref.watch(connectivityWatcherProvider),
    background: ref.watch(backgroundSyncProvider),
    push: ref.watch(pushMessagingProvider),
    resumes: ref.watch(appResumesProvider),
  );
  ref.onDispose(() => c.onSignedOut(removeDevice: false));
  return c;
});

final sessionHooksProvider = Provider<SessionHooks>(
  (ref) => ref.watch(syncCoordinatorProvider),
);

/// Settings → Sync status and About (TR-NET-11).
final syncStatusProvider = StreamProvider<SyncStatus>(
  (ref) => ref.watch(syncStoreProvider).watchStatus(),
);

/// The engine state (running, waiting to retry, blocked).
final syncRunStateProvider = StreamProvider<SyncRunState>((ref) {
  final s = ref.watch(syncSchedulerProvider);
  return s.states;
});

final syncIssuesProvider = StreamProvider<List<SyncIssue>>(
  (ref) => ref.watch(syncStoreProvider).watchIssues(),
);

/// TR-NET-11: the last successful sync (About).
final lastSuccessfulSyncProvider = Provider<DateTime?>(
  (ref) => ref.watch(syncStatusProvider).value?.lastSuccessAt,
);
