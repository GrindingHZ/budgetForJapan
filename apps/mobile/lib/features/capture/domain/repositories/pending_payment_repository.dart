import '../entities/capture_input.dart';
import '../entities/waiting_payment.dart';

/// The waiting payments ("Check payments"). The capture worker writes them.
abstract interface class PendingPaymentRepository {
  /// Stores a waiting payment. Returns its id, or null when a saved payment,
  /// a waiting payment or a dropped payment already covers it (BR-DUP-01…04).
  /// The checks and the insert are one transaction that starts with a write
  /// (TR-CAP-01).
  Future<String?> capture(CaptureInput input);

  /// Makes a card for a logged notification when the user says it is a real
  /// payment. No duplicate check applies, now or on save (Koban forceCapture).
  Future<String> forceCapture(CaptureInput input);

  /// The waiting payments, oldest first.
  Stream<List<WaitingPayment>> watchWaiting();

  Future<List<WaitingPayment>> waiting();

  Future<WaitingPayment?> byId(String id);

  /// Writes an edit of a card: edited = true, a new dedup key (unless forced)
  /// and a new counterparty key and class when the name changed.
  Future<void> update(WaitingPayment p);

  /// Removes the card.
  Future<void> delete(String id);

  /// "Not a payment": writes the 30-day drop marker and removes the card (BR-DUP-04).
  Future<void> drop(WaitingPayment p);

  /// What became of the card of a notification (the Notification log,
  /// BR-CAP-03): saved or "Not a payment". Null while it waits, or when
  /// nothing on the phone tells.
  Future<CardOutcome?> outcomeOf(String notificationKey, int postTime);
}

/// The end of a card that waited in Check payments.
enum CardOutcome { saved, notPayment }
