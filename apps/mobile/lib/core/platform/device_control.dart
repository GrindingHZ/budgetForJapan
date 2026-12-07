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

/// The phone, and how BoLui got onto it.
class DeviceInfo {
  const DeviceInfo({
    this.brand = '',
    this.manufacturer = '',
    this.model = '',
    this.release = '',
    this.sdkInt = 0,
    this.sideloaded = false,
  });

  factory DeviceInfo.fromMap(Map<Object?, Object?> m) => DeviceInfo(
    brand: m['brand'] as String? ?? '',
    manufacturer: m['manufacturer'] as String? ?? '',
    model: m['model'] as String? ?? '',
    release: m['release'] as String? ?? '',
    sdkInt: (m['sdkInt'] as num?)?.toInt() ?? 0,
    sideloaded: m['sideloaded'] as bool? ?? false,
  );

  /// `Build.BRAND`, as the phone reports it (for example "Redmi").
  final String brand;

  /// `Build.MANUFACTURER` (for example "Xiaomi").
  final String manufacturer;
  final String model;

  /// The Android version as shown to people (for example "14").
  final String release;
  final int sdkInt;

  /// Installed by hand from an APK file, not from a store or over USB.
  final bool sideloaded;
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

  /// Brand, Android version and install source. An older native side gives the defaults.
  Future<DeviceInfo> deviceInfo() async {
    final m = await _channel.invokeMapMethod<Object?, Object?>('deviceInfo');
    return m == null ? const DeviceInfo() : DeviceInfo.fromMap(m);
  }

  /// The phone maker, lower case (for example "xiaomi").
  Future<String> manufacturer() async =>
      (await _channel.invokeMethod<String>('manufacturer')) ?? '';
}
