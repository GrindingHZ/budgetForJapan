import 'package:flutter/services.dart';

/// One launcher app on the phone.
class InstalledApp {
  const InstalledApp({
    required this.packageName,
    required this.label,
    required this.icon,
  });

  final String packageName;
  final String label;

  /// PNG bytes, or null when the icon did not load.
  final Uint8List? icon;
}

/// Phone features of the device channel `my.bolui.app/device`. One method for
/// each native method (Koban DeviceControl, without receipts and online config).
class DeviceControl {
  DeviceControl([this._channel = const MethodChannel(channelName)]);

  static const channelName = 'my.bolui.app/device';

  final MethodChannel _channel;

  /// Launcher apps other than BoLui, plus the known payment apps that are
  /// installed (TR-CAP-04 `<queries>`). One row for each package. Not sorted.
  Future<List<InstalledApp>> installedApps() async {
    final rows = await _channel.invokeListMethod<Map<Object?, Object?>>(
      'installedApps',
    );
    return [
      for (final r in rows ?? const <Map<Object?, Object?>>[])
        InstalledApp(
          packageName: r['packageName']! as String,
          label: r['label']! as String,
          icon: r['icon'] as Uint8List?,
        ),
    ];
  }

  /// The label of each package. The package name stands in when the app is not visible.
  Future<Map<String, String>> appLabels(Iterable<String> packages) async {
    final m = await _channel.invokeMapMethod<String, String>('appLabels', {
      'packages': packages.toList(),
    });
    return m ?? const {};
  }

  Future<int> sdkInt() async => (await _channel.invokeMethod<int>('sdkInt'))!;

  Future<String> versionName() async =>
      (await _channel.invokeMethod<String>('versionName'))!;

  Future<int> versionCode() async =>
      (await _channel.invokeMethod<int>('versionCode'))!;

  Future<bool> notificationsAllowed() async =>
      (await _channel.invokeMethod<bool>('notificationsAllowed'))!;

  /// Asks for the alerts permission (Android 13+). True when granted.
  Future<bool> requestNotificationPermission() async =>
      (await _channel.invokeMethod<bool>('requestNotificationPermission'))!;

  Future<void> openAppNotificationSettings() =>
      _channel.invokeMethod<void>('openAppNotificationSettings');

  Future<void> openAppInfo() => _channel.invokeMethod<void>('openAppInfo');

  /// The phone maker, lower case (for example "xiaomi").
  Future<String> manufacturer() async =>
      (await _channel.invokeMethod<String>('manufacturer')) ?? '';
}
