import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/providers.dart';
import '../../../../core/di/repositories.dart';
import '../../../../core/platform/capture_host.dart';
import '../../../../core/platform/listener_control.dart';
import '../../domain/repositories/pending_payment_repository.dart';
import '../../domain/usecases/force_capture.dart';

/// Which rows of the log show (Koban LogFilter). Waiting: the text became a card.
/// Not a payment: BoLui skipped it. No text: the notification had no text.
enum LogFilter { all, waiting, notPayment, noText }

bool _skipped(NotificationDisposition d) =>
    d != NotificationDisposition.waiting &&
    d != NotificationDisposition.pending &&
    d != NotificationDisposition.infoOnly;

/// The rows that [f] lets through (Koban filterLog). A card already saved or
/// dropped ([outcomes] by row id) no longer waits.
List<LoggedNotification> filterLog(
  List<LoggedNotification> rows,
  LogFilter f, {
  Map<String, CardOutcome> outcomes = const {},
}) => switch (f) {
  LogFilter.all => rows,
  LogFilter.waiting => [
    for (final n in rows)
      if (n.disposition == NotificationDisposition.waiting &&
          !outcomes.containsKey(n.id))
        n,
  ],
  LogFilter.notPayment => [
    for (final n in rows)
      if (_skipped(n.disposition) &&
          n.disposition != NotificationDisposition.skippedEmpty)
        n,
  ],
  LogFilter.noText => [
    for (final n in rows)
      if (n.disposition == NotificationDisposition.skippedEmpty) n,
  ],
};

/// True when the row can become a card by hand: skipped as no rule, duplicate,
/// error or not a payment (BR-CAP-08 keeps every amount; this covers a wrong
/// duplicate or a wrong template, ADR 0025).
bool canForce(LoggedNotification n) =>
    n.disposition == NotificationDisposition.skippedDuplicate ||
    n.disposition == NotificationDisposition.skippedNotPayment ||
    n.disposition == NotificationDisposition.skippedNoRule ||
    n.disposition == NotificationDisposition.skippedError;

class NotificationLogState {
  const NotificationLogState({
    this.rows,
    this.filter = LogFilter.all,
    this.forced = const {},
    this.outcomes = const {},
  });

  /// Newest first. Null until the first read.
  final List<LoggedNotification>? rows;
  final LogFilter filter;

  /// Rows that got a card on this visit.
  final Set<String> forced;

  /// By row id: what became of a card that waited (saved, "Not a payment").
  /// The row's disposition still says waiting; this is the newer word.
  final Map<String, CardOutcome> outcomes;

  List<LoggedNotification> get shown =>
      filterLog(rows ?? const [], filter, outcomes: outcomes);

  NotificationLogState copyWith({
    List<LoggedNotification>? rows,
    LogFilter? filter,
    Set<String>? forced,
    Map<String, CardOutcome>? outcomes,
  }) => NotificationLogState(
    rows: rows ?? this.rows,
    filter: filter ?? this.filter,
    forced: forced ?? this.forced,
    outcomes: outcomes ?? this.outcomes,
  );
}

/// The Notification log (BR-CAP-03): reads the native log every 2 s while open.
class NotificationLogController extends Notifier<NotificationLogState> {
  Timer? _timer;
  bool _reading = false;

  static const poll = Duration(seconds: 2);

  @override
  NotificationLogState build() {
    ref.onDispose(() => _timer?.cancel());
    _timer = Timer.periodic(poll, (_) => refresh());
    Future.microtask(refresh);
    return const NotificationLogState();
  }

  ListenerControl get _listener => ref.read(listenerControlProvider);

  Future<void> refresh() async {
    if (_reading) return;
    _reading = true;
    try {
      final rows = await _listener.recentNotifications();
      final outcomes = await _outcomes(rows);
      // The log may have closed during the read.
      if (ref.mounted) state = state.copyWith(rows: rows, outcomes: outcomes);
    } catch (_) {
      if (ref.mounted && state.rows == null) {
        state = state.copyWith(rows: const []);
      }
    } finally {
      _reading = false;
    }
  }

  /// The native log keeps "waiting" after the card is saved or dropped in
  /// Check payments: the phone's data tells what became of it.
  Future<Map<String, CardOutcome>> _outcomes(
    List<LoggedNotification> rows,
  ) async {
    final pending = ref.read(pendingPaymentRepositoryProvider);
    final out = <String, CardOutcome>{};
    for (final r in rows) {
      final key = r.key;
      if (r.disposition != NotificationDisposition.waiting || key == null) {
        continue;
      }
      final o = await pending.outcomeOf(key, r.postTime);
      if (o != null) out[r.id] = o;
    }
    return out;
  }

  void setFilter(LogFilter f) => state = state.copyWith(filter: f);

  Future<void> clear() async {
    final ids = [
      for (final r in state.rows ?? const <LoggedNotification>[]) r.id,
    ];
    await _listener.clearLog(ids: ids);
    if (ref.mounted) await refresh();
  }

  /// "It's a payment": makes a card for the row. False when it has no amount.
  Future<bool> force(LoggedNotification n) async {
    final ok =
        await ForceCapture(
          pending: ref.read(pendingPaymentRepositoryProvider),
          myAccounts: ref.read(myAccountsRepositoryProvider),
          overrides: ref.read(counterpartyOverrideRepositoryProvider),
        ).call(
          sourcePackage: n.packageName,
          rawText: n.body,
          title: n.title,
          postTime: n.postTime,
        );
    if (ok && ref.mounted) {
      state = state.copyWith(forced: {...state.forced, n.id});
    }
    return ok;
  }
}

final notificationLogControllerProvider =
    NotifierProvider.autoDispose<
      NotificationLogController,
      NotificationLogState
    >(NotificationLogController.new);
