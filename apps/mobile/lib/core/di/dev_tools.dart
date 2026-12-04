import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/presentation/providers/session_controller.dart';
import '../../features/settings/domain/dev_tools/dev_tools.dart';
import 'ai_reading.dart';
import 'notifications.dart';
import 'providers.dart';
import 'repositories.dart';
import 'session.dart';

/// Composition root of the Developer options data tools: Delete all data,
/// Fill 2026 with sample data and Add 3–5 waiting payments.

final resetAllDataProvider = Provider<ResetAllData>(
  (ref) => ResetAllData(
    online: () => ref.read(onlineFeaturesEnabledProvider),
    resetServer: () => ref.read(accountRepositoryProvider).resetMyData(),
    useProfile: (me) =>
        ref.read(sessionControllerProvider.notifier).useProfile(me),
    local: ref.watch(localAccountDataProvider),
    engine: ref.watch(syncEngineProvider),
    alsoClear: [
      () => ref.read(listenerControlProvider).clearLog(),
      () => ref.read(notificationsRepositoryProvider).clearCursor(),
    ],
    onWiped: () => ref.read(accountDataGenerationProvider.notifier).bump(),
  ),
);

final fillSampleYearProvider = Provider<FillSampleYear>(
  (ref) => FillSampleYear(
    payments: ref.watch(paymentRepositoryProvider),
    store: ref.watch(syncStoreProvider),
    engine: ref.watch(syncEngineProvider),
    online: () => ref.read(onlineFeaturesEnabledProvider),
    clock: ref.watch(clockProvider),
    ids: ref.watch(idGeneratorProvider),
  ),
);

final addWaitingPaymentsProvider = Provider<AddWaitingPayments>(
  (ref) => AddWaitingPayments(
    pending: ref.watch(pendingPaymentRepositoryProvider),
    myAccounts: ref.watch(myAccountsRepositoryProvider),
    overrides: ref.watch(counterpartyOverrideRepositoryProvider),
    signedIn: () async => ref.read(onlineFeaturesEnabledProvider),
    readWithAi: () => ref.read(aiReadingDrainProvider).run(),
    clock: ref.watch(clockProvider),
  ),
);
