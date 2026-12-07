import 'package:bolui/core/platform/device_control.dart';
import 'package:bolui/core/platform/listener_control.dart';

/// The native listener in memory.
class FakeListenerControl implements ListenerControl {
  bool accessGranted = true;
  bool connected = true;
  bool batteryIgnored = false;
  bool xiaomi = false;
  ReconnectResult reconnectResult = ReconnectResult.attempted;
  List<LoggedNotification> log = [];
  final List<String> calls = [];

  @override
  Future<bool> isAccessGranted() async => accessGranted;

  @override
  Future<bool> isConnected() async => connected;

  @override
  Future<void> ensureActive() async => calls.add('ensureActive');

  @override
  Future<ReconnectResult> reconnect() async {
    calls.add('reconnect');
    return reconnectResult;
  }

  @override
  Future<void> openAccessSettings() async => calls.add('openAccessSettings');

  @override
  Future<bool> isBatteryOptimizationIgnored() async => batteryIgnored;

  @override
  Future<void> openBatteryOptimizationSettings() async =>
      calls.add('openBatteryOptimizationSettings');

  @override
  Future<bool> isXiaomiFamily() async => xiaomi;

  @override
  Future<BackgroundSettingsResult> openBackgroundSettings() async {
    calls.add('openBackgroundSettings');
    return BackgroundSettingsResult.genericBattery;
  }

  @override
  Future<List<LoggedNotification>> recentNotifications() async => log;

  @override
  Future<ListenerState> listenerState() async => ListenerState(
    isConnected: connected,
    lastConnectedAt: null,
    lastDisconnectedAt: null,
    totalCaptured: log.length,
  );

  @override
  Future<void> clearLog({Iterable<String>? ids}) async {
    if (ids == null) {
      log = [];
    } else {
      final drop = ids.toSet();
      log = [
        for (final r in log)
          if (!drop.contains(r.id)) r,
      ];
    }
  }

  @override
  Future<bool> snapshotActive() async => connected;
}

/// The device channel in memory.
class FakeDeviceControl implements DeviceControl {
  List<InstalledApp> apps = const [
    InstalledApp(packageName: 'com.maybank2u.life', label: 'MAE', icon: null),
    InstalledApp(
      packageName: 'my.com.tngdigital.ewallet',
      label: "Touch 'n Go eWallet",
      icon: null,
    ),
    InstalledApp(packageName: 'com.example.chat', label: 'Chat', icon: null),
  ];
  int sdk = 34;
  final List<String> calls = [];

  @override
  Future<List<InstalledApp>> installedApps() async => apps;

  @override
  Future<Map<String, String>> appLabels(Iterable<String> packages) async => {
    for (final p in packages)
      p: apps.where((a) => a.packageName == p).firstOrNull?.label ?? p,
  };

  @override
  Future<int> sdkInt() async => sdk;

  @override
  Future<String> versionName() async => '0.1.0';

  @override
  Future<int> versionCode() async => 1;

  @override
  Future<bool> notificationsAllowed() async => true;

  @override
  Future<bool> requestNotificationPermission() async {
    calls.add('requestNotificationPermission');
    return true;
  }

  @override
  Future<void> openAppNotificationSettings() async =>
      calls.add('openAppNotificationSettings');

  @override
  Future<void> openAppInfo() async => calls.add('openAppInfo');

  @override
  Future<String> manufacturer() async => 'google';

  DeviceInfo info = const DeviceInfo(
    brand: 'google',
    manufacturer: 'Google',
    release: '14',
    sdkInt: 34,
  );

  @override
  Future<DeviceInfo> deviceInfo() async => info;
}
