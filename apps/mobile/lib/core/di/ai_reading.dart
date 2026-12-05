import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/capture/data/datasources/remote/capture_extract_remote.dart';
import '../../features/capture/data/datasources/remote/capture_templates_remote.dart';
import '../../features/capture/data/repositories/ai_reading_store_impl.dart';
import '../../features/capture/data/repositories/template_store_impl.dart';
import '../../features/capture/data/services/own_names.dart';
import '../../features/capture/domain/repositories/ai_reading_repositories.dart';
import '../../features/capture/domain/repositories/template_repositories.dart';
import '../../features/capture/domain/usecases/ai_reading_drain.dart';
import '../../features/capture/domain/usecases/template_sync.dart';
import '../network/api_client.dart';
import 'providers.dart';
import 'repositories.dart';
import 'session.dart';
import 'suggestions.dart';

/// The AI reading of captured notifications (BR-AIX, ADR 0024) and the
/// template sync (ADR 0025). The app runs the drain on start, resume and
/// sign-in (core/router/app_lifecycle.dart);
/// the workmanager task runs it after a capture
/// (features/capture/data/services/background_ai_reading.dart).

final aiReadingStoreProvider = Provider<AiReadingStore>(
  (ref) => DriftAiReadingStore(ref.watch(databaseProvider)),
);

final captureExtractApiProvider = Provider<CaptureExtractApi?>(
  (ref) => DioCaptureExtractApi(ref.watch(apiDioProvider)),
);

final ownNamesProvider = Provider<OwnNamesSource>(
  (ref) => MyAccountsAndProfileNames(
    myAccounts: ref.watch(myAccountsRepositoryProvider),
    profileName: () async =>
        (await ref.read(sessionStoreProvider).cachedMe())?.displayName,
  ),
);

/// Learned templates, promotion channels and template feedback (ADR 0025).
final templateStoreProvider = Provider<TemplateStore>(
  (ref) => DriftTemplateStore(
    ref.watch(databaseProvider),
    clock: ref.watch(clockProvider),
  ),
);

final captureTemplatesApiProvider = Provider<CaptureTemplatesApi?>(
  (ref) => DioCaptureTemplatesApi(ref.watch(apiDioProvider)),
);

/// Runs at the end of each drain run (ADR 0025).
final templateSyncProvider = Provider<TemplateSync?>((ref) {
  final api = ref.watch(captureTemplatesApiProvider);
  return api == null
      ? null
      : TemplateSync(store: ref.watch(templateStoreProvider), api: api);
});

/// Signed in with consent and online, like the crowd lookups (BR-AIX-01).
final aiReadingDrainProvider = Provider<AiReadingDrain>(
  (ref) => AiReadingDrain(
    store: ref.watch(aiReadingStoreProvider),
    api: ref.watch(captureExtractApiProvider),
    allowed: () => ref.read(lookupGateProvider).allowed(),
    names: ref.watch(ownNamesProvider),
    clock: ref.watch(clockProvider),
    myAccounts: ref.watch(myAccountsRepositoryProvider),
    overrides: ref.watch(counterpartyOverrideRepositoryProvider),
    templates: ref.watch(templateSyncProvider),
  ),
);
