import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';

/// TR-NET-09: watches the network and calls back when it comes back (from
/// "none" to any connection). The sync feature runs its trigger there.
class ConnectivityWatcher {
  ConnectivityWatcher({Stream<List<ConnectivityResult>>? changes})
    : _changes = changes;

  final Stream<List<ConnectivityResult>>? _changes;
  StreamSubscription<List<ConnectivityResult>>? _sub;
  bool _offline = false;

  static bool _isOffline(List<ConnectivityResult> r) =>
      r.isEmpty || r.every((x) => x == ConnectivityResult.none);

  /// Calls [onOnline] each time the phone goes from offline to online.
  void start(void Function() onOnline) {
    _sub?.cancel();
    final changes = _changes ?? Connectivity().onConnectivityChanged;
    _sub = changes.listen((r) {
      final offline = _isOffline(r);
      if (_offline && !offline) onOnline();
      _offline = offline;
    }, onError: (Object _) {});
  }

  void stop() {
    _sub?.cancel();
    _sub = null;
  }
}
