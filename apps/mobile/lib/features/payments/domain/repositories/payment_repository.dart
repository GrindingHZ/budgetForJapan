import '../../../../core/utils/undoable.dart';
import '../../../capture/domain/entities/waiting_payment.dart';
import '../../../capture/domain/rules/counterparty_class.dart';
import '../entities/payment.dart';
import '../entities/payment_type.dart';

/// The saved payments. Every write goes through the outbox (TR-SYN-01).
abstract interface class PaymentRepository {
  /// Saved payments that are not deleted, newest first.
  Stream<List<Payment>> watchAll();

  /// Saved payments with paidAt in [startMs, endMs), newest first.
  Stream<List<Payment>> watchInRange(int startMs, int endMs);

  /// The [count] newest saved payments.
  Stream<List<Payment>> watchLatest(int count);

  Stream<Payment?> watchById(String id);

  Future<Payment?> byId(String id);

  /// Saves a waiting payment the user confirmed, with the values of the card.
  /// [categoryId] is the picked category (the card's own one wins when null).
  /// Returns false when a saved payment already covers it (duplicate re-check,
  /// BR-CHK-03). One transaction, so a capture of the other isolate cannot race it.
  Future<bool> saveConfirmed(WaitingPayment card, {String? categoryId});

  /// A payment typed in by hand (BR-CHK-08). Returns its id.
  Future<String> addManual(ManualPaymentInput input);

  /// Saves [payments] as they are (Developer options sample data), each
  /// through the outbox, in one transaction. Their ids and dedup keys must be
  /// new.
  Future<void> importAll(List<Payment> payments);

  /// True when a saved payment, deleted or not, has a dedup key that starts
  /// with [prefix].
  Future<bool> hasDedupKeyPrefix(String prefix);

  /// The dedup keys of saved payments, deleted or not, that start with
  /// [prefix].
  Future<Set<String>> dedupKeysWithPrefix(String prefix);

  /// Saves an edit of [edited] (amount, shop, type, date, note, category…).
  /// With [applyToPast] and a new category, the other saved payments of the
  /// same counterparty key and type get it too (BR-CAT-06); the result is the
  /// Undo of that change, or null when no other payment changed.
  Future<Undoable?> update(Payment edited, {bool applyToPast = false});

  /// N of "Also change the past N payments to `<counterparty>`?" (BR-CAT-06).
  Future<int> countPastForCounterparty({
    required String counterpartyKey,
    required PaymentType type,
    required String categoryId,
    required String excludeId,
  });

  /// Changes the category of one payment, and with [applyToPast] of the past
  /// payments of the counterparty (BR-CAT-06). The Undo puts every payment back.
  Future<Undoable> recategorise(
    String id,
    String? categoryId, {
    required bool applyToPast,
  });

  /// Soft delete (TR-SYN-06). The Undo brings it back. Null when missing.
  Future<Undoable?> delete(String id);

  /// BR-OWN-03.
  Future<void> setOwnTransfer(String id, bool value);

  Future<void> setHiddenFromLeaderboards(String id, bool value);

  /// BR-KEY-02 "This is a shop" / "This is a person": stores the user's
  /// setting for [counterpartyKey] and gives every saved payment with that key
  /// the class. Returns how many payments changed.
  Future<int> setCounterpartyClass(
    String counterpartyKey,
    CounterpartyClass value,
  );

  /// The ids of the [count] categories of [type] with the most saved payments.
  Stream<List<String>> watchMostUsedCategoryIds(PaymentType type, int count);
}
