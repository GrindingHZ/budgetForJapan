import '../entities/my_account.dart';
import '../rules/counterparty_class.dart';

/// My accounts (BR-OWN-02). Synced.
abstract interface class MyAccountsRepository {
  Stream<List<MyAccount>> watchAll();

  /// The counterparty keys of My accounts.
  Future<Set<String>> keys();

  /// Adds [label] (a name as the bank prints it). Returns the new account, or
  /// null when the label has no key or is already there.
  Future<MyAccount?> add(String label);

  Future<void> remove(String id);
}

/// The user's "This is a shop" / "This is a person" setting (BR-KEY-02). Synced.
abstract interface class CounterpartyOverrideRepository {
  Future<CounterpartyClass?> classFor(String counterpartyKey);

  Future<Map<String, CounterpartyClass>> all();

  Future<void> set(String counterpartyKey, CounterpartyClass value);
}
