import '../repositories/my_accounts_repository.dart';
import '../repositories/pending_payment_repository.dart';
import '../rules/payment_rules.dart';
import 'build_capture_input.dart';

/// "It's a payment" in the Notification log: a card for a logged notification,
/// with no duplicate check (Koban forceCapture). Returns false when the text
/// has no RM or MYR amount.
class ForceCapture {
  ForceCapture({
    required PendingPaymentRepository pending,
    required MyAccountsRepository myAccounts,
    required CounterpartyOverrideRepository overrides,
  }) : _pending = pending,
       _myAccounts = myAccounts,
       _overrides = overrides;

  final PendingPaymentRepository _pending;
  final MyAccountsRepository _myAccounts;
  final CounterpartyOverrideRepository _overrides;

  Future<bool> call({
    required String sourcePackage,
    required String rawText,
    String? title,
    required int postTime,
  }) async {
    final match = PaymentRules.match(sourcePackage, rawText, title: title);
    if (match is! Matched) return false;
    final overrides = await _overrides.all();
    final input = buildCaptureInput(
      match: match,
      rawText: rawText,
      sourcePackage: sourcePackage,
      postTime: postTime,
      notificationKey: null,
      overrideFor: (k) => overrides[k],
      myAccountKeys: await _myAccounts.keys(),
      signedIn: false,
      title: title,
    );
    await _pending.forceCapture(input);
    return true;
  }
}
