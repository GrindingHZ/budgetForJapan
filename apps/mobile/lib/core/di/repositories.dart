import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/capture/data/repositories/my_accounts_repository_impl.dart';
import '../../features/capture/data/repositories/pending_payment_repository_impl.dart';
import '../../features/capture/data/services/payment_apps.dart';
import '../../features/capture/domain/repositories/my_accounts_repository.dart';
import '../../features/capture/domain/repositories/pending_payment_repository.dart';
import '../../features/categories/data/repositories/category_repository_impl.dart';
import '../../features/categories/domain/repositories/category_repository.dart';
import '../../features/check_payments/domain/payment_checks.dart';
import '../../features/payments/data/repositories/payment_repository_impl.dart';
import '../../features/payments/domain/repositories/payment_repository.dart';
import '../../features/suggestions/data/repositories/engine_suggestion_provider.dart';
import '../../features/suggestions/domain/suggestion_provider.dart';
import 'ai_reading.dart';
import 'providers.dart';
import 'suggestions.dart';

/// The composition root: each repository provider is typed as its domain
/// interface and built from its data implementation (TR-ARC-02/03).
/// Features read these; tests override them.

final counterpartyOverrideRepositoryProvider =
    Provider<CounterpartyOverrideRepository>(
      (ref) => CounterpartyOverrideRepositoryImpl(
        ref.watch(databaseProvider),
        ref.watch(outboxWriterProvider),
        clock: ref.watch(clockProvider),
      ),
    );

final myAccountsRepositoryProvider = Provider<MyAccountsRepository>(
  (ref) => MyAccountsRepositoryImpl(
    ref.watch(databaseProvider),
    ref.watch(outboxWriterProvider),
    clock: ref.watch(clockProvider),
    ids: ref.watch(idGeneratorProvider),
  ),
);

final pendingPaymentRepositoryProvider = Provider<PendingPaymentRepository>(
  (ref) => PendingPaymentRepositoryImpl(
    ref.watch(databaseProvider),
    clock: ref.watch(clockProvider),
    ids: ref.watch(idGeneratorProvider),
    overrides: ref.watch(counterpartyOverrideRepositoryProvider),
  ),
);

final paymentRepositoryProvider = Provider<PaymentRepository>(
  (ref) => PaymentRepositoryImpl(
    ref.watch(databaseProvider),
    ref.watch(outboxWriterProvider),
    clock: ref.watch(clockProvider),
    ids: ref.watch(idGeneratorProvider),
    overrides: ref.watch(counterpartyOverrideRepositoryProvider),
  ),
);

final categoryRepositoryProvider = Provider<CategoryRepository>(
  (ref) => CategoryRepositoryImpl(
    ref.watch(databaseProvider),
    ref.watch(outboxWriterProvider),
    ids: ref.watch(idGeneratorProvider),
  ),
);

/// The chosen payment apps (BR-CAP-01).
final paymentAppsProvider = Provider<PaymentApps>(
  (ref) =>
      PaymentApps(ref.watch(prefsProvider), ref.watch(captureHostProvider)),
);

/// The swipe holds of Check payments (UI isolate only, TR-CAP-02). One per app run.
final paymentChecksProvider = Provider<PaymentChecks>((ref) {
  final checks = PaymentChecks(
    pending: ref.watch(pendingPaymentRepositoryProvider),
    payments: ref.watch(paymentRepositoryProvider),
    unitOfWork: ref.watch(unitOfWorkProvider),
    clock: ref.watch(clockProvider),
    templates: ref.watch(templateStoreProvider),
  );
  ref.onDispose(checks.dispose);
  return checks;
});

/// The category suggestions of a card (5.2): the SuggestionEngine over
/// memory, the crowd/AI cache and the most used categories (TR-SUG-01).
final suggestionProviderProvider = Provider<SuggestionProvider>(
  (ref) => EngineSuggestionProvider(
    memory: ref.watch(suggestionMemoryProvider),
    cache: ref.watch(suggestionCacheProvider),
    categories: ref.watch(categoryRepositoryProvider),
    payments: ref.watch(paymentRepositoryProvider),
    clock: ref.watch(clockProvider),
    lookups: ref.watch(suggestionLookupsProvider),
  ),
);
