import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:bolui/core/database/app_database.dart';
import 'package:bolui/core/database/open_database.dart';

/// An in-memory database with the app's connection setup.
AppDatabase memoryDb() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  return AppDatabase(NativeDatabase.memory(setup: configureConnection));
}

/// Row count of one table.
Future<int> countRows(AppDatabase db, String table) async =>
    (await db.customSelect('SELECT COUNT(*) AS c FROM $table').getSingle())
        .read<int>('c');
