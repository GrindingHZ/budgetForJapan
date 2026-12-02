import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Routes of tapped notifications, from the plugin to the UI. A tap that
/// started the app arrives before the UI listens, so the last one is kept
/// until [takePending] reads it.
class NotificationTaps {
  final _opened = StreamController<String>.broadcast();
  String? _pending;

  Stream<String> get opened => _opened.stream;

  void open(String location) {
    if (_opened.hasListener) {
      _opened.add(location);
    } else {
      _pending = location;
    }
  }

  String? takePending() {
    final l = _pending;
    _pending = null;
    return l;
  }

  Future<void> dispose() => _opened.close();
}

final notificationTapsProvider = Provider<NotificationTaps>((ref) {
  final taps = NotificationTaps();
  ref.onDispose(taps.dispose);
  return taps;
});
