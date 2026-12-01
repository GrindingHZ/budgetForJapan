/// Runs several repository calls in one database transaction (TR-CAP-01).
/// Pure interface, so domain code (PaymentChecks) can use it.
abstract interface class UnitOfWork {
  Future<T> run<T>(Future<T> Function() action);
}
