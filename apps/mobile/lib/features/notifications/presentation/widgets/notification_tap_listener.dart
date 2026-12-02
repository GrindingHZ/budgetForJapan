import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/providers.dart';
import '../../../../core/di/session.dart';
import '../../data/services/notification_taps.dart';

/// Opens the route of a tapped notification and, the first time online
/// features are on, asks for the Android 13+ notification permission (one
/// prompt for these and the tracking alerts). Sits once above the router
/// (main.dart); [onOpen] navigates (`router.push`).
class NotificationTapListener extends ConsumerStatefulWidget {
  const NotificationTapListener({
    super.key,
    required this.child,
    required this.onOpen,
  });

  static const permissionAskedKey = 'notifications_permission_asked';

  final Widget child;
  final void Function(String location) onOpen;

  @override
  ConsumerState<NotificationTapListener> createState() =>
      _NotificationTapListenerState();
}

class _NotificationTapListenerState
    extends ConsumerState<NotificationTapListener> {
  StreamSubscription<String>? _sub;

  @override
  void initState() {
    super.initState();
    final taps = ref.read(notificationTapsProvider);
    _sub = taps.opened.listen(widget.onOpen);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final pending = taps.takePending();
      if (pending != null && mounted) widget.onOpen(pending);
    });
    ref.listenManual(onlineFeaturesEnabledProvider, (_, on) {
      if (on) unawaited(_askPermissionOnce());
    }, fireImmediately: true);
  }

  Future<void> _askPermissionOnce() async {
    final prefs = ref.read(prefsProvider);
    if (await prefs.getBool(NotificationTapListener.permissionAskedKey) ??
        false) {
      return;
    }
    await prefs.setBool(NotificationTapListener.permissionAskedKey, true);
    try {
      await ref.read(deviceControlProvider).requestNotificationPermission();
    } catch (_) {
      // No device channel: notifications may just not show.
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
