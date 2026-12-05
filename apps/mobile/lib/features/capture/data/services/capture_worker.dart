import '../../../../core/platform/capture_host.dart';
import '../../../payments/domain/entities/payment_type.dart';
import '../../domain/entities/ai_reading.dart';
import '../../domain/entities/capture_template.dart';
import '../../domain/repositories/ai_reading_repositories.dart';
import '../../domain/repositories/my_accounts_repository.dart';
import '../../domain/repositories/pending_payment_repository.dart';
import '../../domain/repositories/template_repositories.dart';
import '../../domain/rules/ai_reading_rules.dart';
import '../../domain/rules/amount_formatter.dart';
import '../../domain/rules/counterparty_class.dart';
import '../../domain/rules/merchant_normalizer.dart';
import '../../domain/rules/name_mask.dart';
import '../../domain/rules/parsed_expense.dart';
import '../../domain/rules/payment_rules.dart';
import '../../domain/rules/skeleton.dart';
import '../../domain/rules/types.dart';
import '../../domain/usecases/build_capture_input.dart';
import 'payment_apps.dart';

/// The log text of an error: its type only, never the notification text.
String describeError(Object e) => 'Error: ${e.runtimeType}';

/// Reads the native queue, parses each row and saves a card (Koban CaptureWorker).
/// A row leaves the queue only after its card is saved or a final skip is decided.
/// Runs in the capture isolate: no network, no UI timers (TR-CAP-02).
///
/// ADR 0025 order: allowlist, a trusted template, the strict app rules, a
/// promotion channel, the catch-all, no amount. Templates and channels come
/// from the local database only.
class CaptureWorker {
  CaptureWorker({
    required CaptureHost host,
    required PendingPaymentRepository payments,
    required PaymentApps paymentApps,
    MyAccountsRepository? myAccounts,
    CounterpartyOverrideRepository? overrides,
    Future<bool> Function()? isSignedIn,
    AiReadingScheduler? aiReading,
    TemplateStore? templates,
    OwnNamesSource? names,
  }) : _host = host,
       _payments = payments,
       _paymentApps = paymentApps,
       _myAccounts = myAccounts,
       _overrides = overrides,
       _isSignedIn = isSignedIn ?? (() async => false),
       _aiReading = aiReading,
       _templates = templates,
       _names = names;

  final CaptureHost _host;
  final PendingPaymentRepository _payments;
  final PaymentApps _paymentApps;
  final MyAccountsRepository? _myAccounts;
  final CounterpartyOverrideRepository? _overrides;
  final Future<bool> Function() _isSignedIn;
  final AiReadingScheduler? _aiReading;
  final TemplateStore? _templates;
  final OwnNamesSource? _names;

  /// Templates were learned from text with the holder's names as [ME]
  /// (BR-AIX-02), so they read the masked text. Set per run.
  NameMask _mask = NameMask(const []);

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
    try {
      _mask = NameMask(await _names?.names() ?? const []);
    } catch (_) {
      _mask = NameMask(const []);
    }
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
      switch (await _matchTemplate(row)) {
        case _NotPaymentHit():
          await _host.finish(
            row,
            NotificationDisposition.skippedNotPayment,
            'Known non-payment wording',
          );
          return;
        case _PaymentHit(:final match, :final ai):
          await _save(row, match, ai: ai);
          return;
        case null:
      }
      final strict = PaymentRules.matchStrict(
        row.packageName,
        row.text,
        title: row.title,
      );
      if (strict != null) {
        await _save(row, strict);
        return;
      }
      final channel = row.channel;
      if (channel != null &&
          await _templates?.isPromoChannel(row.packageName, channel) == true) {
        await _host.finish(
          row,
          NotificationDisposition.skippedNotPayment,
          'Promotion channel',
        );
        return;
      }
      final match = PaymentRules.matchGeneric(row.text);
      if (match is! Matched) {
        await _host.finish(
          row,
          NotificationDisposition.skippedNoRule,
          'No rule matched this text',
        );
        return;
      }
      await _save(row, match);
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

  /// The first trusted template of the app that fits the masked text. Null
  /// when none fits, or a payment template read no amount: the rules go on.
  Future<_TemplateHit?> _matchTemplate(QueuedNotification row) async {
    final templates = _templates;
    if (templates == null) return null;
    final title = row.title == null ? null : _mask.apply(row.title!);
    final text = _mask.apply(row.text);
    for (final t in await templates.trustedFor(row.packageName)) {
      final m = matchTemplate(
        title: t.title,
        body: t.body,
        amountIndex: t.amountIndex,
        notificationTitle: title,
        text: text,
      );
      if (m == null) continue;
      if (!t.isPayment) return const _NotPaymentHit();
      final reading = _templateReading(t, m);
      final amount = AiReadingRules.amountOf(reading);
      if (amount == null) return null;
      final name = m.counterparty;
      final merchant = name == null || name.contains(NameMask.placeholder)
          ? null
          : MerchantNormalizer.clean(name);
      return _PaymentHit(
        Matched(
          ParsedExpense(
            amount: amount,
            currency: 'MYR',
            merchant: merchant,
            confidence: ParseConfidence.high,
            transactionType: t.type == PaymentType.received
                ? TransactionType.receive
                : TransactionType.withdraw,
            directionClear: t.type != null,
          ),
          CaptureFormat.known,
          kind: switch (t.counterpartyKind) {
            AiCounterpartyKind.business => RuleKind.business,
            AiCounterpartyKind.person ||
            AiCounterpartyKind.ownAccount => RuleKind.person,
            AiCounterpartyKind.unknown => null,
          },
        ),
        reading,
      );
    }
    return null;
  }

  /// The card's AI reading from a template, so the AI merge and suggestion
  /// rules treat it as a reading (ADR 0025).
  static AiReading _templateReading(CaptureTemplate t, SkeletonMatch m) =>
      AiReading(
        isPayment: true,
        type: t.type,
        amountSen: m.amountSen,
        currency: 'MYR',
        counterparty: m.counterparty,
        counterpartyKind: t.counterpartyKind,
        // A spending wording with a shop is shared by every shop: the
        // category comes from the shop's own suggestions, not the template.
        categoryId: t.type == PaymentType.spent && m.counterparty != null
            ? null
            : t.categoryId,
        confidence: templateConfidence,
        templateId: t.id,
      );

  /// The confidence of a template reading.
  static const double templateConfidence = 0.9;

  Future<void> _save(
    QueuedNotification row,
    Matched match, {
    AiReading? ai,
  }) async {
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
      channel: row.channel,
      ai: ai,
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
  }
}

sealed class _TemplateHit {
  const _TemplateHit();
}

final class _NotPaymentHit extends _TemplateHit {
  const _NotPaymentHit();
}

final class _PaymentHit extends _TemplateHit {
  const _PaymentHit(this.match, this.ai);

  final Matched match;
  final AiReading ai;
}
