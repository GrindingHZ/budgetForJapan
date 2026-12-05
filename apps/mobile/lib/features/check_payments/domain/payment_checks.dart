import 'dart:async';

import '../../../core/config/constants.dart';
import '../../../core/utils/clock.dart';
import '../../../core/utils/unit_of_work.dart';
import '../../capture/domain/entities/waiting_payment.dart';
import '../../capture/domain/repositories/pending_payment_repository.dart';
import '../../capture/domain/repositories/template_repositories.dart';
import '../../payments/domain/repositories/payment_repository.dart';
import 'check_rules.dart';

enum ConfirmResult { saved, alreadySaved, dropped }

class _Held {
  _Held(this.ids, this.save, this.categories);

  final List<String> ids;
  final bool save;
  final Map<String, String?> categories;
  Timer? timer;
}

bool _sameIds(List<String> a, List<String> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// The swipes of Check payments: the hold for the Undo window, Undo and the
/// commit (BR-CHK-02). A port of Koban `PaymentChecks`.
///
/// Only the UI isolate has this class (TR-CAP-02). The capture isolate uses only
/// [PendingPaymentRepository], so it has no timers and no hidden cards.
/// Each commit is one transaction, so it is atomic across the two isolates.
class PaymentChecks {
  PaymentChecks({
    required PendingPaymentRepository pending,
    required PaymentRepository payments,
    required UnitOfWork unitOfWork,
    Duration hold = AppConstants.undoWindow,
    Clock clock = const SystemClock(),
    TemplateStore? templates,
  }) : _pending = pending,
       _payments = payments,
       _uow = unitOfWork,
       _hold = hold,
       _clock = clock,
       _templates = templates;

  final PendingPaymentRepository _pending;
  final PaymentRepository _payments;
  final UnitOfWork _uow;
  final Duration _hold;
  final Clock _clock;
  final TemplateStore? _templates;

  /// The hold and Undo window: 6 s (Appendix A).
  Duration get holdWindow => _hold;

  _Held? _held;

  /// The held cards and the cards whose commit runs now. They do not show.
  final Set<String> _hidden = {};
  final _hiddenChanged = StreamController<void>.broadcast();

  /// Cards a commit deleted. They do not show while the old rows are still in a stream.
  final Set<String> _gone = {};

  final _results = StreamController<ConfirmResult>.broadcast();
  int _running = 0;
  Completer<void>? _idle;

  /// The result of each commit that found its card.
  Stream<ConfirmResult> get results => _results.stream;

  /// True while a hold waits for its window to end.
  bool get hasHold => _held != null;

  /// Completes when no commit runs. A test seam.
  Future<void> get idle =>
      _running == 0 ? Future.value() : (_idle ??= Completer<void>()).future;

  bool _shows(WaitingPayment p, int nowMs) =>
      !_hidden.contains(p.id) &&
      !_gone.contains(p.id) &&
      !heldForAi(p, nowMs: nowMs);

  /// The waiting payments, oldest first, without the hidden cards and the
  /// cards held while the AI reads them (ADR 0025).
  Stream<List<WaitingPayment>> watchVisible() {
    late final StreamController<List<WaitingPayment>> controller;
    StreamSubscription<void>? hiddenSub;
    StreamSubscription<List<WaitingPayment>>? rowsSub;
    List<WaitingPayment>? rows;
    Timer? release;
    void emit() {
      final all = rows;
      if (all == null) return;
      final ids = {for (final p in all) p.id};
      _gone.retainWhere(ids.contains);
      final now = _clock.nowMs();
      controller.add([
        for (final p in all)
          if (_shows(p, now)) p,
      ]);
      // A held card shows when its hold ends, even with no new rows.
      release?.cancel();
      release = null;
      final ends = [
        for (final p in all)
          if (heldForAi(p, nowMs: now))
            p.createdAt + AppConstants.aiReadingHold.inMilliseconds,
      ];
      if (ends.isNotEmpty) {
        final next = ends.reduce((a, b) => a < b ? a : b);
        release = Timer(Duration(milliseconds: next - now), emit);
      }
    }

    controller = StreamController<List<WaitingPayment>>(
      onListen: () {
        hiddenSub = _hiddenChanged.stream.listen((_) => emit());
        rowsSub = _pending.watchWaiting().listen((r) {
          rows = r;
          emit();
        }, onError: controller.addError);
      },
      onCancel: () async {
        release?.cancel();
        await hiddenSub?.cancel();
        await rowsSub?.cancel();
      },
    );
    return controller.stream;
  }

  Stream<int> watchVisibleCount() => watchVisible().map((l) => l.length);

  /// The number of waiting payments [watchVisible] shows. One fresh read.
  Future<int> visibleCount() async {
    final now = _clock.nowMs();
    return [
      for (final p in await _pending.waiting())
        if (_shows(p, now)) p,
    ].length;
  }

  /// Writes an edit of a card at once.
  Future<void> update(WaitingPayment p) => _pending.update(p);

  /// Holds a swipe for the Undo window, then commits it. An earlier hold of
  /// other cards commits at once. The same card again only replaces the choice
  /// and starts the window again. [categoryId] is the picked category to save.
  void hold(String id, {required bool save, String? categoryId}) =>
      holdAll([id], save: save, categories: {id: categoryId});

  /// Holds one choice for several cards: one window, one Undo (BR-CHK-06).
  void holdAll(
    List<String> ids, {
    required bool save,
    Map<String, String?> categories = const {},
  }) {
    final previous = _held;
    _held = null;
    if (previous != null) {
      previous.timer?.cancel();
      if (!_sameIds(previous.ids, ids)) _launchCommit(previous);
    }
    ids.forEach(_hide);
    final entry = _Held(ids, save, categories);
    entry.timer = Timer(_hold, () {
      if (!identical(_held, entry)) return;
      _held = null;
      _launchCommit(entry);
    });
    _held = entry;
  }

  /// Releases the hold without a write. Returns false when nothing is held.
  bool undo() {
    final entry = _held;
    if (entry == null) return false;
    _held = null;
    entry.timer?.cancel();
    entry.ids.forEach(_show);
    return true;
  }

  /// Commits the hold now (app to background, BR-CHK-02). Safe to call again.
  void flushHold() {
    final entry = _held;
    if (entry == null) return;
    _held = null;
    entry.timer?.cancel();
    _launchCommit(entry);
  }

  void _hide(String id) {
    if (_hidden.add(id)) _hiddenChanged.add(null);
  }

  void _show(String id) {
    if (_hidden.remove(id)) _hiddenChanged.add(null);
  }

  void _launchCommit(_Held entry) {
    _running++;
    _commit(entry).whenComplete(() {
      if (--_running == 0) {
        _idle?.complete();
        _idle = null;
      }
    });
  }

  Future<void> _commit(_Held entry) async {
    try {
      final votes = <String, bool>{};
      final results = await _uow.run(() async {
        final done = <(String, ConfirmResult)>[];
        for (final id in entry.ids) {
          final payment = await _pending.byId(id);
          if (payment == null) continue;
          final templateId = payment.templateId;
          if (templateId != null) votes[templateId] = entry.save;
          if (entry.save) {
            final inserted = await _payments.saveConfirmed(
              payment,
              categoryId: entry.categories[id],
            );
            // A payment covers the card in both outcomes, so the card goes.
            await _pending.delete(payment.id);
            done.add((
              id,
              inserted ? ConfirmResult.saved : ConfirmResult.alreadySaved,
            ));
            continue;
          }
          await _pending.drop(payment);
          done.add((id, ConfirmResult.dropped));
        }
        return done;
      });
      for (final (id, result) in results) {
        _gone.add(id);
        _results.add(result);
      }
      await _vote(votes);
    } catch (_) {
      // The rows stay, so the cards show again and the user can swipe them again.
    } finally {
      entry.ids.forEach(_show);
    }
  }

  /// ADR 0025: a saved card votes payment for its template, "Not a payment"
  /// votes not. Sent by the next drain run; a failure here loses one vote.
  Future<void> _vote(Map<String, bool> votes) async {
    for (final MapEntry(key: id, value: isPayment) in votes.entries) {
      try {
        await _templates?.queueFeedback(id, isPayment: isPayment);
      } catch (_) {}
    }
  }

  /// Ends the window, writes the hold and closes the streams.
  Future<void> dispose() async {
    flushHold();
    await idle;
    await _hiddenChanged.close();
    await _results.close();
  }
}
