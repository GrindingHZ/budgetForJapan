import '../entities/plan_targets.dart';

/// The one plan_targets row (BR-BUD-07). Writes go through the outbox (TR-SYN-01).
abstract interface class PlanTargetsRepository {
  Stream<PlanTargets> watch();

  Future<PlanTargets> get();

  /// Throws a ValidationFailure when [targets] break BR-BUD-07.
  Future<void> save(PlanTargets targets);
}
