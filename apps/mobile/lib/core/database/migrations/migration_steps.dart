import 'package:drift/drift.dart';

/// Schema migrations of [AppDatabase]. Version 1 is the first schema (12.4).
///
/// To change the schema: bump `schemaVersion`, add a `from < N` step here, dump
/// the schema (`dart run drift_dev schema dump lib/core/database/app_database.dart
/// drift_schemas/`) and extend test/core/database/database_test.dart.
Future<void> runMigrations(Migrator m, int from, int to) async {
  // No steps yet.
}
