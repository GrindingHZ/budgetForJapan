import 'dart:async';
import 'dart:math';

import '../../../../core/error/failure.dart';
import '../../../../core/utils/clock.dart';
import '../../../../core/utils/ids.dart';
import '../../../../core/utils/periods.dart';
import '../../../auth/domain/entities/me.dart';
import '../../../capture/domain/repositories/my_accounts_repository.dart';
import '../../../capture/domain/repositories/pending_payment_repository.dart';
import '../../../capture/domain/rules/payment_rules.dart';
import '../../../capture/domain/usecases/build_capture_input.dart';
import '../../../insights/domain/entities/insight.dart';
import '../../../payments/domain/repositories/payment_repository.dart';
import '../../../sync/domain/repositories/sync_repositories.dart';
import '../../../sync/domain/usecases/sync_engine.dart';
import 'sample_year.dart';
import 'waiting_pool.dart';

/// The step Delete all data is on, for the progress screen.
enum ResetStep { server, phone, sync }

/// Developer options → Delete all data: the account goes back to how it was
/// right after sign-up and setup. The server deletes everything but the
/// account (POST /v1/me/reset), then the phone wipes its payments, waiting
/// cards, categories, plan, outbox and sync cursors, the notification log
/// and the inbox cursor. Onboarding, payment apps and developer options stay.
///
/// Order: no sync runs from the server step until the phone is wiped (the
/// engine is held), so a push cannot bring the data back; the cursors reset
/// last, in the same transaction as the wipe. When the server step fails,
/// nothing on the phone changes. Signed out, only the phone is wiped.
class ResetAllData {
  ResetAllData({
    required bool Function() online,
    required Future<Me> Function() resetServer,
    required Future<void> Function(Me me) useProfile,
    required LocalAccountData local,
    required SyncEngine engine,
    List<Future<void> Function()> alsoClear = const [],
    void Function()? onWiped,
  }) : _online = online,
       _resetServer = resetServer,
       _useProfile = useProfile,
       _local = local,
       _engine = engine,
       _alsoClear = alsoClear,
       _onWiped = onWiped;

  final bool Function() _online;
  final Future<Me> Function() _resetServer;
  final Future<void> Function(Me me) _useProfile;
  final LocalAccountData _local;
  final SyncEngine _engine;
  final List<Future<void> Function()> _alsoClear;
  final void Function()? _onWiped;

  Future<void> call({void Function(ResetStep step)? onStep}) async {
    final online = _online();
    final me = await _engine.exclusive(() async {
      Me? me;
      if (online) {
        onStep?.call(ResetStep.server);
        me = await _resetServer();
      }
      onStep?.call(ResetStep.phone);
      await _local.removeAll();
      for (final clear in _alsoClear) {
        try {
          await clear();
        } catch (_) {
          // The notification log is native; a phone without it has nothing to clear.
        }
      }
      return me;
    });
    _onWiped?.call();
    if (me == null) return;
    await _useProfile(me);
    onStep?.call(ResetStep.sync);
    // Downloads the default categories again; offline, the next sync does.
    await _engine.run();
  }
}

/// The sample year is already on this phone (Fill 2026 refuses a second
/// copy; Delete all data first).
class SampleYearExists implements Exception {
  const SampleYearExists();
}

/// Where Fill 2026 is: adding payments, or syncing them.
class FillProgress {
  const FillProgress.adding(this.done, this.total) : syncing = false;
  const FillProgress.syncing(this.done, this.total) : syncing = true;

  final bool syncing;
  final int done;
  final int total;
}

/// How much of 2026 to fill.
enum SampleRange { year, threeMonths, month }

/// The first instant of [range] ending at [now]: 1 January 2026, or the same
/// day of the month one or three months back, at midnight MYT.
DateTime sampleRangeStart(SampleRange range, DateTime now) {
  final w = Myt.wall(now);
  return switch (range) {
    SampleRange.year => Myt.instant(SampleYear.year, 1, 1),
    SampleRange.threeMonths => Myt.instant(w.year, w.month - 3, w.day),
    SampleRange.month => Myt.instant(w.year, w.month - 1, w.day),
  };
}

/// The MYT months from [from] to [now], oldest first.
List<YearMonth> monthsFrom(DateTime from, DateTime now) {
  final last = YearMonth.ofInstant(now);
  return [
    for (
      var m = YearMonth.ofInstant(from);
      m.compareTo(last) <= 0;
      m = m.plusMonths(1)
    )
      m,
  ];
}

/// What Fill with sample data did.
class FillResult {
  const FillResult({required this.added, required this.synced});

  final int added;

  /// False when signed out or the sync did not finish (they go next sync).
  final bool synced;
}

/// Developer options → Fill 2026 with sample data: saves [SampleYear] the
/// normal way (each payment through the outbox), in batches of [batchSize]
/// per transaction, then syncs. Only the payments of the range that are not
/// here yet are added, so ranges can overlap; [SampleYearExists] when the
/// whole range is already here.
class FillSampleYear {
  FillSampleYear({
    required PaymentRepository payments,
    required SyncStore store,
    required SyncEngine engine,
    required bool Function() online,
    required Clock clock,
    required IdGenerator ids,
    SampleYear? generator,
    this.batchSize = 200,
  }) : _payments = payments,
       _store = store,
       _engine = engine,
       _online = online,
       _clock = clock,
       _ids = ids,
       _generator = generator ?? SampleYear();

  final PaymentRepository _payments;
  final SyncStore _store;
  final SyncEngine _engine;
  final bool Function() _online;
  final Clock _clock;
  final IdGenerator _ids;
  final SampleYear _generator;
  final int batchSize;

  /// True when the sample set is already on this phone.
  Future<bool> exists() => _payments.hasDedupKeyPrefix(SampleYear.dedupPrefix);

  Future<FillResult> call({
    SampleRange range = SampleRange.year,
    void Function(FillProgress p)? onProgress,
  }) async {
    final from = sampleRangeStart(range, _clock.now()).millisecondsSinceEpoch;
    final here = await _payments.dedupKeysWithPrefix(SampleYear.dedupPrefix);
    final all = [
      for (final p in _generator.generate(
        nowMs: _clock.nowMs(),
        ids: _ids,
        fromMs: from,
      ))
        if (!here.contains(p.dedupKey)) p,
    ];
    if (all.isEmpty) throw const SampleYearExists();
    onProgress?.call(FillProgress.adding(0, all.length));
    for (var i = 0; i < all.length; i += batchSize) {
      final end = min(i + batchSize, all.length);
      await _payments.importAll(all.sublist(i, end));
      onProgress?.call(FillProgress.adding(end, all.length));
    }
    if (!_online()) return FillResult(added: all.length, synced: false);

    final total = (await _store.status()).pending;
    onProgress?.call(FillProgress.syncing(0, total));
    final sub = _store.watchStatus().listen(
      (s) => onProgress?.call(
        FillProgress.syncing((total - s.pending).clamp(0, total), total),
      ),
    );
    try {
      final report = await _engine.run();
      return FillResult(
        added: all.length,
        synced: report.outcome == SyncOutcome.ok,
      );
    } finally {
      await sub.cancel();
    }
  }
}

/// Generate insights was asked while signed out.
class InsightsSignedOut implements Exception {
  const InsightsSignedOut();
}

/// The sync before Generate insights did not finish, so the server may not
/// have the payments yet.
class InsightsNotSynced implements Exception {
  const InsightsNotSynced([this.failure]);

  final Failure? failure;
}

/// Where Generate insights is: syncing, or writing month [current] of
/// [total] (1-based).
class InsightsProgress {
  const InsightsProgress.syncing() : syncing = true, current = 0, total = 0;
  const InsightsProgress.writing(this.current, this.total) : syncing = false;

  final bool syncing;
  final int current;
  final int total;
}

/// Developer options → insights now: syncs so the server has the payments,
/// then writes each month's insight with AI, one at a time, oldest first.
/// The first error stops it and is thrown; months already written stay, and
/// [onWritten] runs whenever at least one was written.
class GenerateInsights {
  GenerateInsights({
    required bool Function() online,
    required SyncEngine engine,
    required Future<GeneratedInsight> Function(String month) generate,
    void Function()? onWritten,
  }) : _online = online,
       _engine = engine,
       _generate = generate,
       _onWritten = onWritten;

  final bool Function() _online;
  final SyncEngine _engine;
  final Future<GeneratedInsight> Function(String month) _generate;
  final void Function()? _onWritten;

  /// Returns how many months got an insight (a month without payments gets
  /// none).
  Future<int> call(
    List<YearMonth> months, {
    void Function(InsightsProgress p)? onProgress,
  }) async {
    if (!_online()) throw const InsightsSignedOut();
    onProgress?.call(const InsightsProgress.syncing());
    final report = await _engine.run();
    if (report.outcome != SyncOutcome.ok) {
      throw InsightsNotSynced(report.failure);
    }
    var written = 0;
    try {
      for (var i = 0; i < months.length; i++) {
        onProgress?.call(InsightsProgress.writing(i + 1, months.length));
        if ((await _generate(months[i].toString())).written) written++;
      }
    } finally {
      if (written > 0) _onWritten?.call();
    }
    return written;
  }
}

/// Developer options → Add 3–5 waiting payments: picks notifications from
/// [WaitingPool], posted in the last few hours, and runs each through the
/// capture path of a real notification: the payment rules, the counterparty
/// key, class and own-transfer checks ([buildCaptureInput]), the duplicate
/// checks and the card insert ([PendingPaymentRepository.capture]), then the
/// AI reading while signed in. Only the native queue is skipped: the app
/// cannot post a notification of another app. A pick the duplicate checks
/// turn away is replaced by the next one in the pool.
class AddWaitingPayments {
  AddWaitingPayments({
    required PendingPaymentRepository pending,
    required MyAccountsRepository myAccounts,
    required CounterpartyOverrideRepository overrides,
    required Future<bool> Function() signedIn,
    required Future<void> Function() readWithAi,
    required Clock clock,
    Random? random,
  }) : _pending = pending,
       _myAccounts = myAccounts,
       _overrides = overrides,
       _signedIn = signedIn,
       _readWithAi = readWithAi,
       _clock = clock,
       _random = random ?? Random();

  final PendingPaymentRepository _pending;
  final MyAccountsRepository _myAccounts;
  final CounterpartyOverrideRepository _overrides;
  final Future<bool> Function() _signedIn;
  final Future<void> Function() _readWithAi;
  final Clock _clock;
  final Random _random;

  /// How far back the notifications are posted.
  static const window = Duration(hours: 4);

  /// Returns how many cards were added.
  Future<int> call() async {
    final want = WaitingPool.count(_random);
    final overrides = await _overrides.all();
    final mine = await _myAccounts.keys();
    final signedIn = await _signedIn();
    final now = _clock.nowMs();
    var added = 0;
    var ai = false;
    for (final n in WaitingPool.shuffled(_random)) {
      if (added == want) break;
      final match = PaymentRules.match(n.packageName, n.text, title: n.title);
      if (match is! Matched) continue;
      final postTime =
          now -
          Duration(minutes: 2).inMilliseconds -
          _random.nextInt(window.inMilliseconds);
      final input = buildCaptureInput(
        match: match,
        rawText: n.text,
        sourcePackage: n.packageName,
        postTime: postTime,
        notificationKey:
            '0|${n.packageName}|${_random.nextInt(1 << 30)}|null|10${_random.nextInt(900) + 100}',
        overrideFor: (key) => overrides[key],
        myAccountKeys: mine,
        signedIn: signedIn,
        title: n.title,
      );
      if (await _pending.capture(input) == null) continue;
      added++;
      ai = ai || input.sendToAi;
    }
    if (ai) unawaited(_readWithAi().catchError((Object _) {}));
    return added;
  }
}
