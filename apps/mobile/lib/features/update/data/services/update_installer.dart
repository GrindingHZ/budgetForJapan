import 'package:flutter/services.dart';

/// The result of the Android package installer.
enum InstallStatus { success, pendingUserAction, failure }

/// The APK is not this app (package name) or not the offered version code.
/// The native side made no install session (TC-UPD-01).
class WrongApk implements Exception {
  const WrongApk();
}

/// The native installer of updates (my.bolui.app/update). Port of Koban
/// `UpdateInstaller`.
abstract interface class UpdateInstaller {
  /// The version code of the installed app.
  Future<int> versionCode();

  /// The application id of the installed app (my.bolui.app or my.bolui.app.dev).
  Future<String> packageName();

  /// True when Android lets BoLui install apps ("Install unknown apps").
  Future<bool> canInstall();

  /// Opens the "Install unknown apps" page of BoLui.
  Future<void> openInstallSettings();

  /// Gives the APK at [path] to the package installer. The native side first
  /// checks that the APK is [expectedPackage] with [expectedVersionCode] and
  /// throws [WrongApk] when not.
  Future<void> install(
    String path, {
    required String expectedPackage,
    required int expectedVersionCode,
  });

  /// Sets the handler for the installer status. A new handler replaces the old one.
  void onStatus(void Function(InstallStatus status, String? message) handler);
}

class ChannelUpdateInstaller implements UpdateInstaller {
  ChannelUpdateInstaller([this._channel = const MethodChannel(channelName)]);

  static const channelName = 'my.bolui.app/update';

  /// The error code of the native ApkCheck refusal.
  static const wrongApkCode = 'WRONG_APK';

  final MethodChannel _channel;

  @override
  Future<int> versionCode() async =>
      (await _channel.invokeMethod<int>('versionCode'))!;

  @override
  Future<String> packageName() async =>
      (await _channel.invokeMethod<String>('packageName'))!;

  @override
  Future<bool> canInstall() async =>
      (await _channel.invokeMethod<bool>('canInstall'))!;

  @override
  Future<void> openInstallSettings() =>
      _channel.invokeMethod<void>('openInstallSettings');

  @override
  Future<void> install(
    String path, {
    required String expectedPackage,
    required int expectedVersionCode,
  }) async {
    try {
      await _channel.invokeMethod<void>('install', {
        'path': path,
        'expectedPackage': expectedPackage,
        'expectedVersionCode': expectedVersionCode,
      });
    } on PlatformException catch (e) {
      if (e.code == wrongApkCode) throw const WrongApk();
      rethrow;
    }
  }

  @override
  void onStatus(void Function(InstallStatus status, String? message) handler) {
    _channel.setMethodCallHandler((call) async {
      if (call.method != 'installStatus') return;
      final args = call.arguments as Map<Object?, Object?>;
      final status = switch (args['status']) {
        'success' => InstallStatus.success,
        'pendingUserAction' => InstallStatus.pendingUserAction,
        _ => InstallStatus.failure,
      };
      handler(status, args['message'] as String?);
    });
  }
}
