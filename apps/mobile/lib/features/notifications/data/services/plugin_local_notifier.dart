import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/widgets.dart' show basicLocaleListResolution;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../../../core/l10n/l10n.dart';
import '../../domain/entities/app_notification.dart';
import '../../domain/repositories/notifications_repository.dart';
import 'notification_texts.dart';

/// [LocalNotifier] over flutter_local_notifications. Works in the UI isolate
/// and in the workmanager isolate; [onTap] gets the route of a tapped
/// notification while the UI runs.
class PluginLocalNotifier implements LocalNotifier {
  PluginLocalNotifier({FlutterLocalNotificationsPlugin? plugin, this.onTap})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const channelId = 'social';

  final FlutterLocalNotificationsPlugin _plugin;
  final void Function(String location)? onTap;
  Future<bool>? _ready;

  Future<bool> _init() => _ready ??= () async {
    try {
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('ic_stat_bolui'),
        ),
        onDidReceiveNotificationResponse: (r) {
          final location = _location(r.payload);
          if (location != null) onTap?.call(location);
        },
      );
      return true;
    } catch (_) {
      return false;
    }
  }();

  static String? _location(String? payload) =>
      payload != null && payload.startsWith('/') ? payload : null;

  @override
  Future<String?> launchLocation() async {
    if (!await _init()) return null;
    try {
      final d = await _plugin.getNotificationAppLaunchDetails();
      if (d == null || !d.didNotificationLaunchApp) return null;
      return _location(d.notificationResponse?.payload);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> show(AppNotification n, {String? location}) async {
    if (!await _init()) return;
    final l = lookupAppLocalizations(
      basicLocaleListResolution(
        PlatformDispatcher.instance.locales,
        AppLocalizations.supportedLocales,
      ),
    );
    final texts = notificationTexts(n, l);
    try {
      await _plugin.show(
        id: notificationId(n.id),
        title: texts.title,
        body: texts.body,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            channelId,
            l.notifChannelSocial,
            when: n.createdAt.millisecondsSinceEpoch,
            autoCancel: true,
          ),
        ),
        payload: location,
      );
    } catch (_) {
      // No plugin (tests): nothing to show.
    }
  }
}
