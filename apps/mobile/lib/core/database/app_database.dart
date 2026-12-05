import 'package:drift/drift.dart';
import 'package:decimal/decimal.dart';

import 'converters.dart';
import 'default_categories.dart';
import 'migrations/migration_steps.dart';

part 'app_database.g.dart';

/// The BoLui database (spec 12.4). Both isolates (UI and capture) open the same
/// file with WAL and busy_timeout = 5000 ms (TR-CAP-01, see open_database.dart).
@DriftDatabase(
  include: {
    'tables/payments.drift',
    'tables/pending.drift',
    'tables/categories.drift',
    'tables/accounts.drift',
    'tables/suggestions.drift',
    'tables/sync.drift',
    'tables/templates.drift',
    'queries/capture_queries.drift',
    'queries/payment_queries.drift',
  },
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  /// Version 4 (ADR 0025: learned templates). A schema change adds a step in
  /// migrations/migration_steps.dart and a test in
  /// test/core/database/database_test.dart.
  @override
  int get schemaVersion => 4;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await seedDefaults(this);
    },
    onUpgrade: (m, from, to) => runMigrations(this, m, from, to),
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}

/// Seeds the default categories (spec 5.1) and the 50/30/20 targets. They are
/// written as synced with updatedAt 0, so the first pull of an account always
/// wins over the phone's untouched defaults (TR-SYN-05). Safe to call again.
Future<void> seedDefaults(AppDatabase db) => db.batch((b) {
  b.insertAll(db.categories, [
    for (final (i, c) in defaultCategories.indexed)
      CategoriesCompanion.insert(
        id: c.id,
        name: c.name,
        type: c.type,
        bucket: Value(c.bucket),
        countsAsIncome: Value(c.countsAsIncome),
        canonicalId: Value(c.id),
        colorHex: c.colorHex,
        isDefault: const Value(true),
        sortOrder: Value(i),
        updatedAt: 0,
        syncState: const Value('synced'),
      ),
  ], mode: InsertMode.insertOrIgnore);
  b.insert(
    db.planTargets,
    PlanTargetsCompanion.insert(
      id: planTargetsId,
      needsPct: defaultNeedsPct,
      wantsPct: defaultWantsPct,
      savingsPct: defaultSavingsPct,
      updatedAt: 0,
      syncState: const Value('synced'),
    ),
    mode: InsertMode.insertOrIgnore,
  );
});
