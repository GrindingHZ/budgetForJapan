import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/data/datasources/remote/account_remote.dart';
import '../../features/auth/data/gateways/clerk_auth_gateway.dart';
import '../../features/auth/data/gateways/session_auth_gateway.dart';
import '../../features/auth/data/repositories/account_repository_impl.dart';
import '../../features/auth/data/repositories/prefs_session_store.dart';
import '../../features/auth/domain/entities/me.dart';
import '../../features/auth/domain/repositories/account_repository.dart';
import '../../features/auth/domain/repositories/auth_gateway.dart';
import '../../features/auth/domain/repositories/session_repositories.dart';
import '../../features/auth/presentation/providers/session_controller.dart';
import '../../features/posts/domain/entities/post.dart';
import '../../features/sync/data/datasources/local/sync_local_store.dart';
import '../../features/sync/data/datasources/remote/sync_remote.dart';
import '../../background_main.dart';
import '../../features/sync/data/services/platform_services.dart';
import '../../features/sync/data/services/sync_coordinator.dart';
import '../../features/sync/domain/entities/sync_models.dart';
import '../../features/sync/domain/repositories/sync_repositories.dart';
import '../../features/sync/domain/usecases/sync_engine.dart';
import '../../features/sync/domain/usecases/sync_scheduler.dart';
import '../config/env.dart';
import '../network/api_client.dart';
import '../network/connectivity_watcher.dart';
import 'notifications.dart';
import 'providers.dart';
import 'social.dart';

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

/// TR-AUT-01: Clerk (email + one-time code).
final clerkGatewayProvider = Provider<AuthGateway>(
  (ref) => ClerkAuthGateway(publishableKey: Env.clerkPublishableKey),
);

final Provider<AuthGateway> authGatewayProvider = Provider<AuthGateway>(
  (ref) => SessionAuthGateway(
    clerk: ref.watch(clerkGatewayProvider),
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
  Future<void> onUnauthorized() => _onUnauthorized();
}

/// BR-ACC-01 / BR-PRV-01: online features run only signed in with consent.
final onlineFeaturesEnabledProvider = Provider<bool>(
  (ref) => ref.watch(sessionControllerProvider).isOnline,
);

/// The signed-in account, or null when signed out. It keeps its value through
/// the sign-in steps (different account, consent, profile), so it changes
/// once per sign-in or sign-out. Providers that hold per-account UI state
/// (selected month, filters, tabs) watch it to start over for the next
/// account.
class SessionUserId extends Notifier<String?> {
  @override
  String? build() {
    ref.listen(sessionControllerProvider, (_, s) {
      if (s.stage == SessionStage.signedIn) state = s.me?.id;
      if (s.stage == SessionStage.signedOut) state = null;
    });
    final s = ref.read(sessionControllerProvider);
    return s.isOnline ? s.me?.id : null;
  }

  @override
  bool updateShouldNotify(String? previous, String? next) => previous != next;
}

final sessionUserIdProvider = NotifierProvider<SessionUserId, String?>(
  SessionUserId.new,
);

/// Goes up each time the account's data is wiped (Developer options →
/// Delete all data) while the same account stays signed in. Providers that
/// keep server data (feed, my posts, insights) watch it to load again, like
/// they watch [sessionUserIdProvider].
class AccountDataGeneration extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;
}

final accountDataGenerationProvider =
    NotifierProvider<AccountDataGeneration, int>(AccountDataGeneration.new);

/// The Me tab header: loading while the session restores, then the signed-in
/// profile (null when not signed in).
final signedInProfileProvider = Provider<AsyncValue<Me?>>((ref) {
  final s = ref.watch(sessionControllerProvider);
  if (s.stage == SessionStage.loading) return const AsyncLoading();
  return AsyncData(s.isOnline ? s.me : null);
});

/// Uploads a prepared square photo and makes it my profile photo (Me).
final saveProfilePhotoProvider = Provider<Future<void> Function(PreparedPhoto)>(
  (ref) => ref.read(sessionControllerProvider.notifier).changeProfilePhoto,
);

/// Removes my profile photo (Me).
final removeProfilePhotoProvider = Provider<Future<void> Function()>(
  (ref) => ref.read(sessionControllerProvider.notifier).removeProfilePhoto,
);

/// Signs out (BR-ACC-07) from screens outside features/auth (Me, Settings).
final signOutProvider = Provider<Future<void> Function()>(
  (ref) => ref.read(sessionControllerProvider.notifier).signOut,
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
    alsoRemove: [ref.read(postLinksRepositoryProvider).clear],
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
      final report = await engine.run();
      if (report.outcome == SyncOutcome.ok) {
        unawaited(ref.read(notificationPollerProvider).run());
      }
      return report;
    },
    clock: ref.watch(clockProvider),
  );
  ref.onDispose(s.dispose);
  return s;
});

final backgroundSyncProvider = Provider<BackgroundSync>(
  (ref) => WorkmanagerBackgroundSync(backgroundTaskDispatcher),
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
    store: ref.watch(syncStoreProvider),
    connectivity: ref.watch(connectivityWatcherProvider),
    background: ref.watch(backgroundSyncProvider),
    onLeave: () => ref.read(notificationsRepositoryProvider).clearCursor(),
    resumes: ref.watch(appResumesProvider),
  );
  ref.onDispose(c.stop);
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
