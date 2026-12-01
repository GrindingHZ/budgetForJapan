import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/features/update/domain/entities/available_update.dart';
import 'package:bolui/features/update/domain/rules/release_manifest.dart';

import 'update_fakes.dart';

void main() {
  group('TR-UPD-01 latest.json', () {
    test('TC-UPD-01 a higher versionCode is offered', () {
      expect(
        ReleaseManifest.parse(manifest(), 6),
        AvailableUpdate(
          versionCode: 7,
          versionName: '0.7.0',
          apkUrl: 'https://releases.example.test/android/7/app-release.apk',
          sha256: apkSha,
          notes: 'Fixes',
        ),
      );
    });

    test('the same or a lower versionCode is not offered', () {
      expect(ReleaseManifest.parse(manifest(), 7), isNull);
      expect(ReleaseManifest.parse(manifest(), 8), isNull);
    });

    test('the SHA-256 is kept in lower case', () {
      final u = ReleaseManifest.parse(manifest(sha: apkSha.toUpperCase()), 1);
      expect(u!.sha256, apkSha);
    });

    test('a missing or malformed SHA-256 offers nothing', () {
      expect(ReleaseManifest.parse(manifest(sha: 'abc'), 1), isNull);
      expect(ReleaseManifest.parse(manifest(sha: 'z' * 64), 1), isNull);
      final noSha = (jsonDecode(manifest()) as Map)..remove('sha256');
      expect(ReleaseManifest.parse(jsonEncode(noSha), 1), isNull);
    });

    test('an APK link that is not http(s) offers nothing', () {
      expect(
        ReleaseManifest.parse(manifest(apkUrl: 'file:///sdcard/x.apk'), 1),
        isNull,
      );
      expect(ReleaseManifest.parse(manifest(apkUrl: 'not a url'), 1), isNull);
    });

    test('a local stack link (http, LocalStack) is accepted', () {
      final u = ReleaseManifest.parse(
        manifest(apkUrl: 'http://10.0.2.2:4566/bolui-releases/android/7/a.apk'),
        1,
      );
      expect(u, isNotNull);
    });

    test('a versionCode as a string is read; bad JSON offers nothing', () {
      final m = (jsonDecode(manifest()) as Map)..['versionCode'] = '9';
      expect(ReleaseManifest.parse(jsonEncode(m), 1)!.versionCode, 9);
      expect(ReleaseManifest.parse('{', 1), isNull);
      expect(ReleaseManifest.parse('[]', 1), isNull);
      expect(ReleaseManifest.parse('{"versionCode": -1}', 1), isNull);
    });

    test('long notes are cut at 500 characters; no name uses the code', () {
      final m = (jsonDecode(manifest(notes: 'x' * 900)) as Map)
        ..remove('versionName');
      final u = ReleaseManifest.parse(jsonEncode(m), 1)!;
      expect(u.notes.length, ReleaseManifest.maxNotes);
      expect(u.versionName, '7');
    });
  });
}
