import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/features/update/data/repositories/update_repository.dart';
import 'package:bolui/features/update/data/services/update_installer.dart';
import 'package:bolui/features/update/domain/entities/available_update.dart';
import 'package:bolui/features/update/domain/entities/update_state.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'update_fakes.dart';

const t = 100000000;
const manifestUrl =
    'https://github.com/GrindingHZ/budgetForJapan/releases/latest/download/latest.json';
const apkUrl =
    'https://github.com/GrindingHZ/budgetForJapan/releases/download/mobile-v0.7.0/bolui-0.7.0.apk';

/// TR-UPD-01 / TC-UPD-01, a port of Koban update_repository_test with the
/// SHA-256 check.
void main() {
  late FakeUpdateInstaller installer;
  late String cache;
  late FakeHttp http;
  late UpdateCheckStore store;
  late UpdateRepository repo;

  final seven = AvailableUpdate(
    versionCode: 7,
    versionName: '0.7.0',
    apkUrl: apkUrl,
    sha256: apkSha,
    notes: 'Fixes',
  );

  Future<FakeAnswer> defaultAnswer(RequestOptions o) async =>
      o.uri.toString() == manifestUrl
      ? FakeAnswer.text(manifest())
      : FakeAnswer(200, [apkBytes], contentLength: apkBytes.length);

  void make({
    Map<String, Object> prefs = const {},
    String url = manifestUrl,
    Duration noData = const Duration(seconds: 60),
  }) {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData(prefs);
    store = UpdateCheckStore(SharedPreferencesAsync());
    repo = UpdateRepository(
      http: http.dio(),
      store: store,
      installer: installer,
      manifestUrl: url,
      cacheDir: () async => Directory(cache),
      now: () => DateTime.fromMillisecondsSinceEpoch(t),
      noDataLimit: noData,
    );
  }

  Iterable<RequestOptions> downloads() =>
      http.requests.where((r) => r.uri.toString() == apkUrl);

  setUp(() {
    installer = FakeUpdateInstaller();
    http = FakeHttp(defaultAnswer);
    final dir = Directory.systemTemp.createTempSync('bolui_cache');
    cache = dir.path.replaceAll('\\', '/');
    addTearDown(() => dir.deleteSync(recursive: true));
  });

  test(
    'TC-UPD-01 an automatic check finds the update and records the time',
    () async {
      make();
      await repo.check(manual: false);
      expect(repo.state.value, UpdateAvailable(seven));
      expect(await store.lastCheck(), t);
      final r = http.requests.single;
      expect(r.headers['User-Agent'], 'BoLui-Android');
      // No API headers: no app version, no account.
      expect(
        r.headers.keys.map((k) => k.toLowerCase()),
        isNot(contains('authorization')),
      );
      expect(
        r.headers.keys.map((k) => k.toLowerCase()),
        isNot(contains('x-app-version')),
      );
    },
  );

  test('a manual check with nothing new says up to date', () async {
    http.answer = (_) async => FakeAnswer.text(manifest(versionCode: 6));
    make();
    await repo.check(manual: true);
    expect(repo.state.value, const UpdateUpToDate());
  });

  test('an automatic check still running when the user checks by hand does '
      'not overwrite "Up to date"', () async {
    final first = Completer<void>();
    var n = 0;
    http.answer = (_) async {
      if (n++ == 0) await first.future;
      return FakeAnswer.text(manifest(versionCode: 6));
    };
    make();
    final auto = repo.check(manual: false);
    await pumpEventQueue();
    final manual = repo.check(manual: true);
    await pumpEventQueue();
    first.complete();
    await Future.wait([auto, manual]);
    expect(repo.state.value, const UpdateUpToDate());
  });

  test('automatic checks while one runs read the manifest once', () async {
    final first = Completer<void>();
    http.answer = (_) async {
      await first.future;
      return FakeAnswer.text(manifest(versionCode: 6));
    };
    make();
    final checks = [repo.check(manual: false), repo.check(manual: false)];
    await pumpEventQueue();
    first.complete();
    await Future.wait(checks);
    expect(http.requests, hasLength(1));
  });

  test('TR-UPD-01 an automatic check the same day sends nothing', () async {
    make(prefs: {UpdateCheckStore.key: t - 1000});
    await repo.check(manual: false);
    expect(http.requests, isEmpty);
    expect(repo.state.value, const UpdateIdle());
  });

  test(
    'a 403 is silent for the automatic check and shown for the manual one',
    () async {
      http.answer = (_) async => FakeAnswer.text('{}', 403);
      make();
      await repo.check(manual: false);
      expect(repo.state.value, const UpdateIdle());
      expect(await store.lastCheck(), t);
      await repo.check(manual: true);
      expect(repo.state.value, const UpdateFailed(UpdateError.checkFailed));
    },
  );

  test('without a manifest URL nothing is sent', () async {
    make(url: '');
    await repo.check(manual: true);
    await repo.check(manual: false);
    expect(http.requests, isEmpty);
    expect(repo.state.value, const UpdateIdle());
    expect(repo.enabled, isFalse);
  });

  test(
    'Download saves the APK, checks the SHA-256, installs it and deletes it',
    () async {
      make();
      await repo.check(manual: false);
      await repo.downloadAndInstall();
      expect(installer.installs, [
        ('$cache/updates/bolui-7.apk', 'my.bolui.app.dev', 7, apkBytes.length),
      ]);
      expect(File('$cache/updates/bolui-7.apk').existsSync(), false);
      expect(repo.state.value, UpdateInstalling(seven));
      expect(downloads().single.headers['User-Agent'], 'BoLui-Android');
    },
  );

  test('the download reports progress', () async {
    http.answer = (o) async => o.uri.toString() == manifestUrl
        ? FakeAnswer.text(manifest())
        : FakeAnswer(200, [
            apkBytes.sublist(0, 2),
            apkBytes.sublist(2),
          ], contentLength: apkBytes.length);
    make();
    await repo.check(manual: false);
    final seen = <UpdateState>[];
    repo.state.addListener(() => seen.add(repo.state.value));
    await repo.downloadAndInstall();
    expect(seen, [
      UpdateDownloading(seven),
      UpdateDownloading(seven, progress: 0.4),
      UpdateDownloading(seven, progress: 1),
      UpdateInstalling(seven),
    ]);
  });

  test('TC-UPD-01 a wrong SHA-256 is refused and never installed', () async {
    http.answer = (o) async => o.uri.toString() == manifestUrl
        ? FakeAnswer.text(manifest(sha: 'ab' * 32))
        : FakeAnswer(200, [apkBytes], contentLength: apkBytes.length);
    make();
    await repo.check(manual: false);
    await repo.downloadAndInstall();
    expect(installer.installs, isEmpty);
    expect(
      repo.state.value,
      UpdateFailed(
        UpdateError.checksumMismatch,
        retry: AvailableUpdate(
          versionCode: 7,
          versionName: '0.7.0',
          apkUrl: apkUrl,
          sha256: 'ab' * 32,
          notes: 'Fixes',
        ),
      ),
    );
    expect(File('$cache/updates/bolui-7.apk').existsSync(), false);
  });

  test(
    'TC-UPD-01 a wrong package or version (native ApkCheck) is refused',
    () async {
      make();
      await repo.check(manual: false);
      installer.installError = const WrongApk();
      await repo.downloadAndInstall();
      expect(
        repo.state.value,
        UpdateFailed(UpdateError.wrongApk, retry: seven),
      );
      expect(File('$cache/updates/bolui-7.apk').existsSync(), false);
    },
  );

  test('two fast taps start one download', () async {
    make();
    await repo.check(manual: false);
    await Future.wait([repo.downloadAndInstall(), repo.downloadAndInstall()]);
    expect(downloads(), hasLength(1));
    expect(installer.installs, hasLength(1));
  });

  test('a download that ends early fails and never installs', () async {
    make();
    await repo.check(manual: false);
    http.answer = (_) async => FakeAnswer(200, [
      [1, 2, 3],
    ], contentLength: 5);
    await repo.downloadAndInstall();
    expect(
      repo.state.value,
      UpdateFailed(UpdateError.downloadFailed, retry: seven),
    );
    expect(installer.installs, isEmpty);
    expect(File('$cache/updates/bolui-7.apk').existsSync(), false);
  });

  test('a download that answers 404 fails with the retry', () async {
    make();
    await repo.check(manual: false);
    http.answer = (_) async => FakeAnswer.text('gone', 404);
    await repo.downloadAndInstall();
    expect(
      repo.state.value,
      UpdateFailed(UpdateError.downloadFailed, retry: seven),
    );
    expect(installer.installs, isEmpty);
  });

  test(
    'a response that never starts fails at the no-data limit and installs nothing',
    () async {
      make(noData: const Duration(milliseconds: 50));
      await repo.check(manual: false);
      final never = Completer<FakeAnswer>();
      http.answer = (_) => never.future;
      await repo.downloadAndInstall();
      expect(
        repo.state.value,
        UpdateFailed(UpdateError.downloadFailed, retry: seven),
      );
      expect(installer.installs, isEmpty);
    },
  );

  test(
    'without the install permission it opens the settings and asks to try again',
    () async {
      make();
      await repo.check(manual: false);
      installer.allowed = false;
      await repo.downloadAndInstall();
      expect(installer.openedSettings, 1);
      expect(await store.lastCheck(), 0);
      expect(
        repo.state.value,
        UpdateFailed(UpdateError.needsPermission, retry: seven),
      );
      expect(downloads(), isEmpty);
      repo.later();
      expect(repo.state.value, UpdateAvailable(seven));
    },
  );

  test('Later while installing goes back to the update', () async {
    make();
    await repo.check(manual: false);
    await repo.downloadAndInstall();
    repo.later();
    expect(repo.state.value, UpdateAvailable(seven));
  });

  test('the install status moves the state', () async {
    make();
    await repo.check(manual: false);
    await repo.downloadAndInstall();
    installer.emit(InstallStatus.pendingUserAction);
    expect(repo.state.value, UpdateInstalling(seven));
    installer.emit(InstallStatus.failure, 'x');
    expect(
      repo.state.value,
      UpdateFailed(UpdateError.installFailed, retry: seven),
    );
    installer.emit(InstallStatus.success);
    expect(repo.state.value, const UpdateIdle());
  });

  test('an old file in the updates folder is removed first', () async {
    make();
    await repo.check(manual: false);
    final old = File('$cache/updates/bolui-5.apk')
      ..createSync(recursive: true)
      ..writeAsStringSync('old');
    await repo.downloadAndInstall();
    expect(old.existsSync(), false);
    expect(installer.installs, hasLength(1));
  });

  test('Later during the permission check cancels the download', () async {
    make();
    await repo.check(manual: false);
    final gate = installer.canInstallGate = Completer<bool>();
    final tap = repo.downloadAndInstall();
    repo.later();
    gate.complete(true);
    await tap;
    expect(repo.state.value, const UpdateIdle());
    expect(downloads(), isEmpty);
    installer.canInstallGate = null;
    await repo.check(manual: true);
    await repo.downloadAndInstall();
    expect(installer.installs, hasLength(1));
  });

  // dio leaves redirects to its adapter (dart:io HttpClient), so a fake
  // adapter cannot show them followed: this uses a loopback server.
  test(
    'GitHub release links: the manifest and the APK follow 302 redirects',
    () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      final base = 'http://${server.address.host}:${server.port}';
      const tag = '/releases/download/mobile-v0.7.0';
      final redirects = <String>[];
      server.listen((req) async {
        final res = req.response;
        final path = req.uri.path;
        void redirect(String to) {
          redirects.add(path);
          res
            ..statusCode = HttpStatus.found
            ..headers.set(HttpHeaders.locationHeader, to);
        }

        switch (path) {
          case '/releases/latest/download/latest.json':
            redirect('$tag/latest.json');
          case '$tag/latest.json':
            redirect('/objects/latest.json?sig=1');
          case '$tag/bolui-0.7.0.apk':
            redirect('/objects/bolui-0.7.0.apk?sig=2');
          case '/objects/latest.json':
            res.write(manifest(apkUrl: '$base$tag/bolui-0.7.0.apk'));
          case '/objects/bolui-0.7.0.apk':
            res
              ..contentLength = apkBytes.length
              ..add(apkBytes);
          default:
            res.statusCode = HttpStatus.notFound;
        }
        await res.close();
      });
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      final dio = UpdateRepository.buildDio();
      addTearDown(dio.close);
      repo = UpdateRepository(
        http: dio,
        store: UpdateCheckStore(SharedPreferencesAsync()),
        installer: installer,
        manifestUrl: '$base/releases/latest/download/latest.json',
        cacheDir: () async => Directory(cache),
        now: () => DateTime.fromMillisecondsSinceEpoch(t),
      );
      await repo.check(manual: true);
      expect(repo.state.value, isA<UpdateAvailable>());
      await repo.downloadAndInstall();
      expect(installer.installs, [
        ('$cache/updates/bolui-7.apk', 'my.bolui.app.dev', 7, apkBytes.length),
      ]);
      expect(redirects, [
        '/releases/latest/download/latest.json',
        '$tag/latest.json',
        '$tag/bolui-0.7.0.apk',
      ]);
    },
  );
}
