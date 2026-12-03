import '../../../../core/platform/capture_host.dart';
import '../../domain/repositories/ai_reading_repositories.dart';
import '../../domain/repositories/my_accounts_repository.dart';
import '../../domain/repositories/pending_payment_repository.dart';
import '../../domain/rules/amount_formatter.dart';
import '../../domain/rules/counterparty_class.dart';
import '../../domain/rules/payment_rules.dart';
import '../../domain/usecases/build_capture_input.dart';
import 'payment_apps.dart';

/// The log text of an error: its type only, never the notification text.
String describeError(Object e) => 'Error: ${e.runtimeType}';

/// Reads the native queue, parses each row and saves a card (Koban CaptureWorker).
/// A row leaves the queue only after its card is saved or a final skip is decided.
/// Runs in the capture isolate: no network, no UI timers (TR-CAP-02).
class CaptureWorker {
  CaptureWorker({
    required CaptureHost host,
    required PendingPaymentRepository payments,
    required PaymentApps paymentApps,
    MyAccountsRepository? myAccounts,
    CounterpartyOverrideRepository? overrides,
    Future<bool> Function()? isSignedIn,
    AiReadingScheduler? aiReading,
  }) : _host = host,
       _payments = payments,
       _paymentApps = paymentApps,
       _myAccounts = myAccounts,
       _overrides = overrides,
       _isSignedIn = isSignedIn ?? (() async => false),
       _aiReading = aiReading;

  final CaptureHost _host;
  final PendingPaymentRepository _payments;
  final PaymentApps _paymentApps;
  final MyAccountsRepository? _myAccounts;
  final CounterpartyOverrideRepository? _overrides;
  final Future<bool> Function() _isSignedIn;
  final AiReadingScheduler? _aiReading;

  Future<void>? _running;
  bool _again = false;

  /// Handle the queue. A call during a run adds no second run: the run goes on.
  Future<void> drain() {
    final running = _running;
    if (running != null) {
      _again = true;
      return running;
    }
    return _running = _run().whenComplete(() => _running = null);
  }

  Future<void> _run() async {
    final apps = await _paymentApps.load();
    var afterId = 0;
    do {
      _again = false;
      while (true) {
        final batch = await _host.takeQueue(afterId);
        if (batch.isEmpty) break;
        afterId = batch.last.id;
        for (final row in batch) {
          await _handle(row, apps);
        }
      }
    } while (_again);
  }

  /// BR-AIX-06: the reading runs in a workmanager task with a network
  /// constraint; this isolate itself stays offline (TR-CAP-02).
  Future<void> _scheduleAiReading() async {
    try {
      await _aiReading?.schedule();
    } catch (_) {
      // The next app start or resume sends it.
    }
  }

  Future<void> _handle(QueuedNotification row, Set<String> apps) async {
    try {
      if (!apps.contains(row.packageName)) {
        await _host.finish(
          row,
          NotificationDisposition.skippedAllowlist,
          'Package not on allowlist',
        );
        return;
      }
      final match = PaymentRules.match(
        row.packageName,
        row.text,
        title: row.title,
      );
      if (match is! Matched) {
        await _host.finish(
          row,
          NotificationDisposition.skippedNoRule,
          'No rule matched this text',
        );
        return;
      }
      final overrides =
          await _overrides?.all() ?? const <String, CounterpartyClass>{};
      final input = buildCaptureInput(
        match: match,
        rawText: row.text,
        sourcePackage: row.packageName,
        postTime: row.postTime,
        notificationKey: row.notificationKey,
        overrideFor: (key) => overrides[key],
        myAccountKeys: await _myAccounts?.keys() ?? const {},
        signedIn: await _isSignedIn(),
        title: row.title,
      );
      final id = await _payments.capture(input);
      if (id == null) {
        await _host.finish(
          row,
          NotificationDisposition.skippedDuplicate,
          'Duplicate within dedup window',
        );
        return;
      }
      final parsed = match.expense;
      await _host.finish(
        row,
        NotificationDisposition.waiting,
        '${parsed.merchant ?? 'Unknown'} · RM ${AmountFormatter.formatDisplay(parsed.amount)}',
      );
      if (input.sendToAi) await _scheduleAiReading();
    } catch (e) {
      // The row stays in the queue. The next wake tries it again (at most 5 tries).
      try {
        await _host.updateLog(
          row.logId,
          NotificationDisposition.skippedError,
          describeError(e),
        );
      } catch (_) {}
    }
  }
}
