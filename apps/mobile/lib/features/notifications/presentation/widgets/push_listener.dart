import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/session.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/push/push_inbox.dart';
import '../../domain/rules/push_routing.dart';

/// Shows pushes that arrive while BoLui is in front as a snack bar with Open,
/// and opens the deep link of a tapped push (TR-PSH-10). Sits once above the
/// router (main.dart); [onOpen] navigates (`router.push`).
class PushListener extends ConsumerStatefulWidget {
  const PushListener({super.key, required this.child, required this.onOpen});

  final Widget child;
  final void Function(String location) onOpen;

  @override
  ConsumerState<PushListener> createState() => _PushListenerState();
}

class _PushListenerState extends ConsumerState<PushListener> {
  final _subs = <StreamSubscription<PushMessage>>[];

  @override
  void initState() {
    super.initState();
    final inbox = ref.read(pushInboxProvider);
    _subs
      ..add(inbox.opened.listen(_open))
      ..add(inbox.foreground.listen(_show));
    // A tap that started the app before this widget listened.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final pending = inbox.takePendingOpen();
      if (pending != null && mounted) _open(pending);
    });
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    super.dispose();
  }

  void _open(PushMessage m) {
    switch (pushActionForData(m.data)) {
      case OpenLocation(:final location):
        widget.onOpen(location);
      case TriggerSync():
        unawaited(ref.read(syncSchedulerProvider).requestNow());
      case IgnorePush():
        break;
    }
  }

  void _show(PushMessage m) {
    final action = pushActionForData(m.data);
    if (action is TriggerSync) {
      unawaited(ref.read(syncSchedulerProvider).requestNow());
      return;
    }
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    final l = context.l10n;
    final text = [
      m.title,
      m.body,
    ].whereType<String>().where((s) => s.trim().isNotEmpty).join(' · ');
    messenger.showSnackBar(
      SnackBar(
        persist: false,
        key: const Key('push-snack'),
        content: Text(text.isEmpty ? l.pushNewMessage : text),
        action: action is OpenLocation
            ? SnackBarAction(label: l.pushOpen, onPressed: () => _open(m))
            : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
