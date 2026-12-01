import '../utils/unit_of_work.dart';
import 'app_database.dart';

/// [UnitOfWork] on one drift transaction. Every repository of the app uses the
/// same [AppDatabase], so their calls inside [run] share the transaction.
class DriftUnitOfWork implements UnitOfWork {
  const DriftUnitOfWork(this._db);

  final AppDatabase _db;

  @override
  Future<T> run<T>(Future<T> Function() action) => _db.transaction(action);
}
