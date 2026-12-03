import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../../../core/config/env.dart';
import '../../../../core/di/providers.dart';
import '../../data/repositories/update_repository.dart';
import '../../data/services/update_installer.dart';
import '../../domain/entities/update_state.dart';

/// The native installer (my.bolui.app/update). Tests override it.
final updateInstallerProvider = Provider<UpdateInstaller>(
  (ref) => ChannelUpdateInstaller(),
);

/// TR-UPD-01: `latest.json` of the latest GitHub release (env file).
final releasesManifestUrlProvider = Provider<String>(
  (ref) => Env.releasesManifestUrl,
);

final updateHttpProvider = Provider<Dio>((ref) {
  final dio = UpdateRepository.buildDio();
  ref.onDispose(dio.close);
  return dio;
});

final updateRepositoryProvider = Provider<UpdateRepository>((ref) {
  final clock = ref.watch(clockProvider);
  final repo = UpdateRepository(
    http: ref.watch(updateHttpProvider),
    store: UpdateCheckStore(ref.watch(prefsProvider)),
    installer: ref.watch(updateInstallerProvider),
    manifestUrl: ref.watch(releasesManifestUrlProvider),
    cacheDir: getTemporaryDirectory,
    now: clock.now,
  );
  ref.onDispose(repo.dispose);
  return repo;
});

/// The updater state for the screens (follows [UpdateRepository.state]).
class UpdateStateNotifier extends Notifier<UpdateState> {
  @override
  UpdateState build() {
    final repo = ref.watch(updateRepositoryProvider);
    void listener() => state = repo.state.value;
    repo.state.addListener(listener);
    ref.onDispose(() => repo.state.removeListener(listener));
    return repo.state.value;
  }
}

final updateStateProvider = NotifierProvider<UpdateStateNotifier, UpdateState>(
  UpdateStateNotifier.new,
);

/// The installed version name and code (Check for updates screen).
final installedVersionProvider = FutureProvider.autoDispose<(String, int)>((
  ref,
) async {
  final code = await ref.watch(updateInstallerProvider).versionCode();
  String name;
  try {
    name = await ref.watch(deviceControlProvider).versionName();
  } catch (_) {
    name = '—';
  }
  return (name, code);
});

/// When the last check ran (ms), 0 = never; re-read whenever the state moves.
final updateLastCheckProvider = FutureProvider.autoDispose<int>((ref) {
  ref.watch(updateStateProvider);
  return UpdateCheckStore(ref.watch(prefsProvider)).lastCheck();
});
