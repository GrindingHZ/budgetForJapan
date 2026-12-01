import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// One push message as the app sees it (TR-PSH-10): the data payload
/// `{type, id}` and, for a notification message, its title and body.
class PushMessage {
  const PushMessage(this.data, {this.title, this.body});

  final Map<String, Object?> data;
  final String? title;
  final String? body;

  String? get type => data['type'] as String?;
  String? get id => data['id'] as String?;

  @override
  String toString() => 'PushMessage($type)';
}

/// The hand-over between the FCM plumbing (features/sync) and the UI
/// (features/notifications): messages that arrive while the app is in front,
/// and taps on a notification. A tap that started the app
/// (`getInitialMessage`) may arrive before the UI listens, so the last
/// unhandled tap is kept until [takePendingOpen] reads it.
class PushInbox {
  final _foreground = StreamController<PushMessage>.broadcast();
  final _opened = StreamController<PushMessage>.broadcast();
  PushMessage? _pendingOpen;

  /// Messages received while the app is in front (shown as a snack bar).
  Stream<PushMessage> get foreground => _foreground.stream;

  /// Taps on a push notification (open the deep link).
  Stream<PushMessage> get opened => _opened.stream;

  void addForeground(PushMessage m) => _foreground.add(m);

  void addOpened(PushMessage m) {
    if (_opened.hasListener) {
      _opened.add(m);
    } else {
      _pendingOpen = m;
    }
  }

  /// The tap that arrived before anyone listened, once.
  PushMessage? takePendingOpen() {
    final m = _pendingOpen;
    _pendingOpen = null;
    return m;
  }

  Future<void> dispose() async {
    await _foreground.close();
    await _opened.close();
  }
}

final pushInboxProvider = Provider<PushInbox>((ref) {
  final inbox = PushInbox();
  ref.onDispose(inbox.dispose);
  return inbox;
});
