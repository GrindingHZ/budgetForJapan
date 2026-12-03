import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/ai_reading.dart';
import '../../../../core/di/background.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/di/session.dart';
import '../../../../core/di/suggestions.dart';
import '../../../../core/utils/clock.dart';
import '../../../suggestions/domain/repositories/suggestion_repositories.dart';
import '../../domain/usecases/ai_reading_drain.dart';

/// BR-AIX-06: the workmanager task after a capture. Nothing due: one query and
/// done, before any session work. Otherwise it restores the session as the
/// background sync does and runs one drain. Signed out or without consent:
/// nothing is sent (BR-AIX-01).
Future<AiDrainOutcome> runBackgroundAiReading({
  ProviderContainer Function()? makeContainer,
}) async {
  WidgetsFlutterBinding.ensureInitialized();
  final container =
      makeContainer?.call() ??
      await backgroundContainer(
        overrides: [lookupGateProvider.overrideWithValue(const _OpenGate())],
      );
  try {
    final now = container.read(clockProvider).nowMs();
    if (!await container.read(aiReadingStoreProvider).hasDue(nowMs: now)) {
      return AiDrainOutcome.nothing;
    }
    final session = container.read(sessionStoreProvider);
    if (!await session.signedIn()) return AiDrainOutcome.gateClosed;
    final me = await session.cachedMe();
    if (me == null || me.needsConsent) return AiDrainOutcome.gateClosed;
    if (await container.read(authGatewayProvider).restore() == null) {
      return AiDrainOutcome.gateClosed;
    }
    return await container.read(aiReadingDrainProvider).run();
  } catch (_) {
    return AiDrainOutcome.failed;
  } finally {
    container.dispose();
  }
}

/// The checks above already ran; the network constraint covers online.
class _OpenGate implements LookupGate {
  const _OpenGate();

  @override
  Future<bool> allowed() async => true;
}
