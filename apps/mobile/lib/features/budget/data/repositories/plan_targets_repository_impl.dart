import 'package:drift/drift.dart';

import '../../../../core/database/app_database.dart' as d;
import '../../../../core/database/default_categories.dart';
import '../../../../core/database/outbox_writer.dart';
import '../../../../core/database/sync_entities.dart';
import '../../../../core/error/failure.dart';
import '../../domain/entities/plan_targets.dart';
import '../../domain/repositories/plan_targets_repository.dart';

PlanTargets _fromRow(d.PlanTargetRow? r) => r == null
    ? PlanTargets.defaults
    : PlanTargets(
        needsPct: r.needsPct,
        wantsPct: r.wantsPct,
        savingsPct: r.savingsPct,
      );

/// The plan_targets row "plan" on drift. Writes go through [OutboxWriter]
/// (TR-SYN-01).
class PlanTargetsRepositoryImpl implements PlanTargetsRepository {
  PlanTargetsRepositoryImpl(this._db, this._outbox);

  final d.AppDatabase _db;
  final OutboxWriter _outbox;

  SimpleSelectStatement<d.PlanTargets, d.PlanTargetRow> _query() =>
      _db.select(_db.planTargets)..where((t) => t.id.equals(planTargetsId));

  @override
  Stream<PlanTargets> watch() => _query().watchSingleOrNull().map(_fromRow);

  @override
  Future<PlanTargets> get() async => _fromRow(await _query().getSingleOrNull());

  @override
  Future<void> save(PlanTargets targets) async {
    // BR-BUD-07: whole numbers 0–100 that add up to 100.
    if (!targets.isValid) {
      throw const ValidationFailure('plan targets must add up to 100');
    }
    final existing = await _query().getSingleOrNull();
    await _outbox.savePlanTargets(
      d.PlanTargetRow(
        id: planTargetsId,
        needsPct: targets.needsPct,
        wantsPct: targets.wantsPct,
        savingsPct: targets.savingsPct,
        updatedAt: existing?.updatedAt ?? 0,
        syncState: SyncStates.dirty,
      ),
    );
  }
}
