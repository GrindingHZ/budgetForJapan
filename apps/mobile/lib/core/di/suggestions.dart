import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/suggestions/data/datasources/local/suggestion_local_datasource.dart';
import '../../features/suggestions/data/datasources/remote/suggestion_lookup_remote.dart';
import '../../features/suggestions/data/services/lookup_gate.dart';
import '../../features/suggestions/data/services/suggestion_lookup_service.dart';
import '../../features/suggestions/domain/repositories/suggestion_repositories.dart';
import '../network/api_client.dart';
import 'providers.dart';
import 'repositories.dart';
import 'session.dart';

/// The suggestion data of spec 5.2 / 12.5 (composition root, typed as the
/// domain interfaces). Tests override [suggestionLookupApiProvider] with an
/// HTTP spy and [lookupGateProvider] with signed in / online.

/// Personal memory: the TR-SUG-02 query on drift.
final suggestionMemoryProvider = Provider<SuggestionMemorySource>(
  (ref) => DriftSuggestionMemory(ref.watch(databaseProvider)),
);

/// suggestion_cache + suggestion_lookup_queue.
final suggestionCacheProvider = Provider<SuggestionCacheStore>(
  (ref) => DriftSuggestionCache(ref.watch(databaseProvider)),
);

/// POST /v1/suggestions/lookup on the app's API dio.
final suggestionLookupApiProvider = Provider<SuggestionLookupApi?>(
  (ref) => DioSuggestionLookupApi(ref.watch(apiDioProvider)),
);

/// True unless the phone reports no network. A failed check lets the request
/// decide (a failed request keeps the queue).
Future<bool> _online() async {
  try {
    final r = await Connectivity().checkConnectivity();
    return r.isNotEmpty && r.any((x) => x != ConnectivityResult.none);
  } catch (_) {
    return true;
  }
}

/// Signed in and online (BR-ACC-01): crowd lookups and the AI reading.
final lookupGateProvider = Provider<LookupGate>(
  (ref) => CallbackLookupGate(
    signedIn: () async => ref.read(onlineFeaturesEnabledProvider),
    online: _online,
  ),
);

/// The lookups (TR-SUG-03): Check payments opens (the cards' streams ask) and
/// app resume with queued keys.
final suggestionLookupsProvider = Provider<SuggestionLookups>((ref) {
  final service = SuggestionLookupService(
    cache: ref.watch(suggestionCacheProvider),
    api: ref.watch(suggestionLookupApiProvider),
    gate: ref.watch(lookupGateProvider),
    clock: ref.watch(clockProvider),
    overrides: ref.watch(counterpartyOverrideRepositoryProvider),
  );
  // Signing in (or the session finishing loading) asks for the cards that
  // were visible while signed out, and the queue.
  ref.listen<bool>(onlineFeaturesEnabledProvider, (previous, next) {
    if (next && previous != true) service.retryDeferred().ignore();
  });
  return service;
});
