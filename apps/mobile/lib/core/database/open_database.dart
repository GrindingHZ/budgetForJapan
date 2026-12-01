import 'package:drift_flutter/drift_flutter.dart';
import 'package:sqlite3/common.dart' show CommonDatabase;

import 'app_database.dart';

/// The database file name. Both isolates open this file (TR-CAP-01).
const databaseName = 'bolui';

/// The one open of this isolate. A second call gets the same database.
/// A failed open is not kept, so the next call tries again.
Future<AppDatabase>? _opened;

/// Opens the BoLui database of this isolate. Every entry point (main and
/// captureMain) gets the database only from here.
Future<AppDatabase> openAppDatabase() =>
    _opened ??= _open().catchError((Object e, StackTrace s) {
      _opened = null;
      Error.throwWithStackTrace(e, s);
    });

Future<AppDatabase> _open() async {
  final db = AppDatabase(
    driftDatabase(
      name: databaseName,
      native: const DriftNativeOptions(setup: configureConnection),
    ),
  );
  // The first query opens the file and makes or migrates the schema.
  await db.customSelect('SELECT 1').get();
  return db;
}

/// TR-CAP-01: WAL, and one connection waits up to 5 s for a lock. Top-level,
/// because drift sends it to the background isolate.
void configureConnection(CommonDatabase db) {
  db.execute('PRAGMA busy_timeout = 5000');
  db.execute('PRAGMA journal_mode = WAL');
}
