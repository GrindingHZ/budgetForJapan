import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/budget/data/repositories/plan_targets_repository_impl.dart';
import '../../features/budget/domain/repositories/plan_targets_repository.dart';
import 'providers.dart';

/// The 50/30/20 targets (BR-BUD-07), written through the outbox (TR-SYN-01).
final planTargetsRepositoryProvider = Provider<PlanTargetsRepository>(
  (ref) => PlanTargetsRepositoryImpl(
    ref.watch(databaseProvider),
    ref.watch(outboxWriterProvider),
  ),
);
