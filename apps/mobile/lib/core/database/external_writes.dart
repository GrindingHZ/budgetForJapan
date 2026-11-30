import 'dart:async';

import 'app_database.dart';

/// Finds writes of the capture isolate, which has its own connection (Koban
/// ExternalWrites). Drift sees only the writes of its own connection, so on a
/// change this class tells the drift streams of this connection to read again.
/// Polls every 2 s while the app is in front.
class ExternalWrites {
  ExternalWrites(this._db, {Duration every = const Duration(seconds: 2)})
    : _every = every;

  final AppDatabase _db;
  final Duration _every;
  Timer? _timer;
  bool _checking = false;

  /// The last `data_version`. It stays when the polls stop, so a write while
  /// the app is not in front shows at the next start.
  int? _last;

  /// Checks at once, then every 2 s. A second call does nothing.
  void start() {
    if (_timer != null) return;
    _timer = Timer.periodic(_every, (_) => _poll());
    _poll();
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  /// Returns true when another connection wrote since the last check, and then
  /// marks the tables of the cards and the payments as changed. The first check
  /// has nothing to compare, so it counts as a change.
  Future<bool> checkNow() async {
    final row = await _db.customSelect('PRAGMA data_version').getSingle();
    final version = row.read<int>('data_version');
    final changed = version != _last;
    _last = version;
    if (changed) {
      _db.markTablesUpdated({
        _db.pendingPayments,
        _db.payments,
        _db.suggestionLookupQueue,
        _db.myAccounts,
        _db.counterpartyOverrides,
        _db.syncOutbox,
      });
    }
    return changed;
  }

  Future<void> _poll() async {
    if (_checking) return;
    _checking = true;
    try {
      await checkNow();
    } catch (_) {
      // The next poll tries again.
    } finally {
      _checking = false;
    }
  }
}
