import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/features/update/data/services/update_installer.dart';

/// The my.bolui.app/update channel from the Dart side (port of Koban).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const name = 'my.bolui.app/update';
  const channel = MethodChannel(name);
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final calls = <MethodCall>[];

  void answer(Object? Function(MethodCall call) reply) =>
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        return reply(call);
      });

  setUp(calls.clear);
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test(
    'install sends the path, the expected package and version code',
    () async {
      answer((_) => null);
      await ChannelUpdateInstaller().install(
        '/c/updates/bolui-9.apk',
        expectedPackage: 'my.bolui.app',
        expectedVersionCode: 9,
      );
      expect(calls.single.method, 'install');
      expect(calls.single.arguments, {
        'path': '/c/updates/bolui-9.apk',
        'expectedPackage': 'my.bolui.app',
        'expectedVersionCode': 9,
      });
    },
  );

  test('TC-UPD-01 a refused APK becomes WrongApk', () async {
    answer((_) => throw PlatformException(code: 'WRONG_APK'));
    await expectLater(
      ChannelUpdateInstaller().install(
        '/c/updates/bolui-9.apk',
        expectedPackage: 'my.bolui.app',
        expectedVersionCode: 9,
      ),
      throwsA(isA<WrongApk>()),
    );
  });

  test('other native errors stay PlatformExceptions', () async {
    answer((_) => throw PlatformException(code: 'INSTALL'));
    await expectLater(
      ChannelUpdateInstaller().install(
        '/x.apk',
        expectedPackage: 'my.bolui.app',
        expectedVersionCode: 9,
      ),
      throwsA(isA<PlatformException>()),
    );
  });

  test('version code, package name and permission', () async {
    answer(
      (c) => switch (c.method) {
        'versionCode' => 12,
        'packageName' => 'my.bolui.app.dev',
        'canInstall' => false,
        _ => null,
      },
    );
    final i = ChannelUpdateInstaller();
    expect(await i.versionCode(), 12);
    expect(await i.packageName(), 'my.bolui.app.dev');
    expect(await i.canInstall(), false);
    await i.openInstallSettings();
    expect(calls.last.method, 'openInstallSettings');
  });

  test('the native status comes back typed', () async {
    final seen = <(InstallStatus, String?)>[];
    ChannelUpdateInstaller().onStatus((s, m) => seen.add((s, m)));
    for (final status in ['pendingUserAction', 'success', 'other']) {
      await messenger.handlePlatformMessage(
        name,
        const StandardMethodCodec().encodeMethodCall(
          MethodCall('installStatus', {'status': status, 'message': 'm'}),
        ),
        (_) {},
      );
    }
    expect(seen, [
      (InstallStatus.pendingUserAction, 'm'),
      (InstallStatus.success, 'm'),
      (InstallStatus.failure, 'm'),
    ]);
  });
}
