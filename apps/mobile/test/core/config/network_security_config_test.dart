import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:xml/xml.dart';

/// TC-NET-01 / TR-NET-03 (build test): the network security config each
/// flavor gets (its own file, else main). Fails if prod allows clear text.
void main() {
  XmlDocument configOf(String flavor) {
    final own = File(
      'android/app/src/$flavor/res/xml/network_security_config.xml',
    );
    final file = own.existsSync()
        ? own
        : File('android/app/src/main/res/xml/network_security_config.xml');
    return XmlDocument.parse(file.readAsStringSync());
  }

  List<String> cleartextDomains(XmlDocument d) => [
    for (final dc in d.findAllElements('domain-config'))
      if (dc.getAttribute('cleartextTrafficPermitted') == 'true')
        for (final dom in dc.findElements('domain')) dom.innerText.trim(),
  ];

  bool baseCleartext(XmlDocument d) => d
      .findAllElements('base-config')
      .any((b) => b.getAttribute('cleartextTrafficPermitted') != 'false');

  test('prod: HTTPS only, system CAs only', () {
    final d = configOf('prod');
    expect(cleartextDomains(d), isEmpty);
    expect(d.findAllElements('domain-config'), isEmpty);
    expect(baseCleartext(d), isFalse);
    expect(d.findAllElements('debug-overrides'), isEmpty);
    expect(
      d.findAllElements('certificates').map((c) => c.getAttribute('src')),
      ['system'],
    );
  });

  test(
    'dev: clear text only to 10.0.2.2 and localhost, user CAs in debug only',
    () {
      final d = configOf('dev');
      expect(cleartextDomains(d), ['10.0.2.2', 'localhost']);
      expect(baseCleartext(d), isFalse);
      expect(
        d
            .findAllElements('debug-overrides')
            .expand((o) => o.findAllElements('certificates'))
            .map((c) => c.getAttribute('src')),
        ['user'],
      );
    },
  );

  test(
    'the manifest points at the config and never allows clear text globally',
    () {
      for (final dir in Directory(
        'android/app/src',
      ).listSync().whereType<Directory>()) {
        final m = File('${dir.path}/AndroidManifest.xml');
        if (!m.existsSync()) continue;
        expect(
          m.readAsStringSync(),
          isNot(contains('usesCleartextTraffic="true"')),
          reason: m.path,
        );
      }
      final main = XmlDocument.parse(
        File('android/app/src/main/AndroidManifest.xml').readAsStringSync(),
      );
      expect(
        main
            .findAllElements('application')
            .single
            .getAttribute('android:networkSecurityConfig'),
        '@xml/network_security_config',
      );
    },
  );

  test(
    'TR-CAP-04: <queries> lists the payment apps, no QUERY_ALL_PACKAGES',
    () {
      final text = File(
        'android/app/src/main/AndroidManifest.xml',
      ).readAsStringSync();
      expect(text, isNot(contains('QUERY_ALL_PACKAGES')));
      final packages = XmlDocument.parse(text)
          .findAllElements('package')
          .map((p) => p.getAttribute('android:name'))
          .toSet();
      expect(packages, {
        'com.maybank2u.life',
        'my.com.tngdigital.ewallet',
        'com.grabtaxi.passenger',
        'com.google.android.apps.walletnfcrel',
      });
      for (final p in [
        'BIND_NOTIFICATION_LISTENER_SERVICE',
        'FOREGROUND_SERVICE',
        'FOREGROUND_SERVICE_SPECIAL_USE',
        'RECEIVE_BOOT_COMPLETED',
        'POST_NOTIFICATIONS',
        'REQUEST_INSTALL_PACKAGES',
        'INTERNET',
        'CAMERA',
      ]) {
        expect(text, contains(p));
      }
    },
  );

  test('TR-NET-02: two flavors with their ids and names', () {
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();
    expect(gradle, contains('applicationId = "my.bolui.app"'));
    expect(gradle, contains('applicationIdSuffix = ".dev"'));
    expect(
      RegExp(
        r'create\("(\w+)"\) \{\s+dimension = "env"',
      ).allMatches(gradle).map((m) => m[1]),
      ['dev', 'prod'],
    );
    for (final name in ['"BoLui Dev"', '"BoLui"']) {
      expect(gradle, contains(name));
    }
    expect(gradle, contains('minSdk = 26'));
  });

  test('TR-NET-01: every env file has the keys and the right ENV_NAME', () {
    const expected = {'local': 'dev', 'local-usb': 'dev', 'prod': 'prod'};
    for (final MapEntry(key: name, value: env) in expected.entries) {
      final json =
          jsonDecode(File('env/$name.json').readAsStringSync())
              as Map<String, Object?>;
      expect(json.keys.toSet(), {
        'API_BASE_URL',
        'CLERK_PUBLISHABLE_KEY',
        'ENV_NAME',
        'RELEASES_MANIFEST_URL',
      }, reason: name);
      expect(json['ENV_NAME'], env, reason: name);
    }
  });

  test('prod: the Render API and the GitHub release manifest', () {
    final prod =
        jsonDecode(File('env/prod.json').readAsStringSync())
            as Map<String, Object?>;
    expect(prod['API_BASE_URL'], 'https://bolui-api.onrender.com');
    expect(prod['CLERK_PUBLISHABLE_KEY'], '');
    expect(
      prod['RELEASES_MANIFEST_URL'],
      'https://github.com/GrindingHZ/budgetForJapan/releases/latest/download/latest.json',
    );
  });

  test(
    'dev builds never check for updates (prod releases would not install)',
    () {
      for (final name in ['local', 'local-usb']) {
        final json =
            jsonDecode(File('env/$name.json').readAsStringSync())
                as Map<String, Object?>;
        expect(json['RELEASES_MANIFEST_URL'], '', reason: name);
      }
    },
  );
}
