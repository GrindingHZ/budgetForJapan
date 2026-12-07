import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/platform/device_control.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel(DeviceControl.channelName);
  final calls = <MethodCall>[];

  setUp(() {
    calls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          return switch (call.method) {
            'installedApps' => [
              {
                'packageName': 'com.maybank2u.life',
                'label': 'MAE',
                'icon': null,
              },
            ],
            'appLabels' => {'com.maybank2u.life': 'MAE'},
            'sdkInt' => 34,
            'deviceInfo' => {
              'brand': 'Redmi',
              'manufacturer': 'Xiaomi',
              'model': 'M1',
              'release': '14',
              'sdkInt': 34,
              'sideloaded': true,
            },
            _ => null,
          };
        });
  });
  tearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null),
  );

  test('the channel name has the BoLui prefix', () {
    expect(DeviceControl.channelName, 'my.bolui.app/device');
  });

  test('installed apps come back as typed rows', () async {
    final apps = await DeviceControl().installedApps();
    expect(apps.single.packageName, 'com.maybank2u.life');
    expect(apps.single.label, 'MAE');
    expect(apps.single.icon, isNull);
  });

  test('app labels send the packages', () async {
    expect(await DeviceControl().appLabels(['com.maybank2u.life']), {
      'com.maybank2u.life': 'MAE',
    });
    expect(calls.single.arguments, {
      'packages': ['com.maybank2u.life'],
    });
  });

  test('sdkInt reads the number', () async {
    expect(await DeviceControl().sdkInt(), 34);
  });

  test('device info comes back typed', () async {
    final info = await DeviceControl().deviceInfo();
    expect(info.brand, 'Redmi');
    expect(info.manufacturer, 'Xiaomi');
    expect(info.release, '14');
    expect(info.sdkInt, 34);
    expect(info.sideloaded, isTrue);
  });
}
