import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/available_update.dart';
import '../../domain/entities/update_state.dart';
import '../../domain/rules/release_manifest.dart';
import '../../domain/rules/update_schedule.dart';
import '../services/update_installer.dart';

/// When the manifest was last read (ms since 1970), in shared_preferences.
class UpdateCheckStore {
  UpdateCheckStore(this._prefs);

  static const key = 'bolui.update.lastCheckMs';

  final SharedPreferencesAsync _prefs;

  Future<int> lastCheck() async => await _prefs.getInt(key) ?? 0;

  Future<void> setLastCheck(int ms) => _prefs.setInt(key, ms);
}

/// The self-updater (TR-UPD-01), a port of Koban `UpdateRepository`: once a
/// day it reads `latest.json` of the latest GitHub release; Download saves the
/// APK to the cache, checks its SHA-256 here and gives it to the native
/// installer, which checks the package name and version code (ApkCheck)
/// before the PackageInstaller session (TC-UPD-01).
class UpdateRepository {
  UpdateRepository({
    required Dio http,
    required UpdateCheckStore store,
    required UpdateInstaller installer,
    required String manifestUrl,
    required Future<Directory> Function() cacheDir,
    required DateTime Function() now,
    this.noDataLimit = const Duration(seconds: 60),
  }) : _http = http,
       _store = store,
       _installer = installer,
       _manifestUrl = manifestUrl,
       _cacheDir = cacheDir,
       _now = now {
    installer.onStatus(_onInstallStatus);
  }

  /// A plain dio: no API headers, no auth. GitHub answers the manifest and
  /// the APK with redirects to its asset host, which GET follows.
  static Dio buildDio() => Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 60),
    ),
  );

  /// The longest wait for data of a download (also for the headers).
  final Duration noDataLimit;

  final Dio _http;
  final UpdateCheckStore _store;
  final UpdateInstaller _installer;
  final String _manifestUrl;
  final Future<Directory> Function() _cacheDir;
  final DateTime Function() _now;

  final _state = ValueNotifier<UpdateState>(const UpdateIdle());

  /// The update of the last download, so Later while installing goes back.
  AvailableUpdate? _inProgress;

  /// True from the tap on Download until the permission check passed.
  var _starting = false;

  ValueListenable<UpdateState> get state => _state;

  /// False when the build has no RELEASES_MANIFEST_URL.
  bool get enabled => _manifestUrl.isNotEmpty;

  bool get _busy =>
      _state.value is UpdateDownloading || _state.value is UpdateInstalling;

  Future<void>? _checking;
  bool _checkingManual = false;

  /// Reads the manifest. Does nothing while busy or when the schedule says no
  /// (automatic: once a day). Errors are silent for the automatic check.
  /// One check runs at a time: an automatic check that ended after a manual
  /// one would replace "Up to date" or the spinner with the idle state.
  Future<void> check({required bool manual}) async {
    var running = _checking;
    if (running != null && (!manual || _checkingManual)) return running;
    while (running != null) {
      await running;
      running = _checking;
      if (running != null && _checkingManual) return running;
    }
    _checkingManual = manual;
    final run = _check(manual: manual);
    _checking = run;
    try {
      await run;
    } finally {
      if (identical(_checking, run)) _checking = null;
    }
  }

  Future<void> _check({required bool manual}) async {
    final now = _now().millisecondsSinceEpoch;
    if (_busy || _starting) return;
    if (!UpdateSchedule.shouldCheck(
      enabled: enabled,
      lastCheckMs: await _store.lastCheck(),
      nowMs: now,
      manual: manual,
    )) {
      return;
    }
    if (manual) _state.value = const UpdateChecking();
    UpdateState next;
    try {
      final versionCode = await _installer.versionCode();
      final r = await _http.get<String>(
        _manifestUrl,
        options: Options(
          responseType: ResponseType.plain,
          // Only these headers: no app version, no account.
          headers: {'User-Agent': 'BoLui-Android', 'Cache-Control': 'no-cache'},
          validateStatus: (_) => true,
        ),
      );
      // Any answer counts, so a 403 or 404 waits a day.
      await _store.setLastCheck(now);
      if (r.statusCode != 200 || r.data == null) {
        next = _failedCheck(manual);
      } else {
        final update = ReleaseManifest.parse(r.data!, versionCode);
        next = update != null
            ? UpdateAvailable(update)
            : manual
            ? const UpdateUpToDate()
            : const UpdateIdle();
      }
    } catch (e) {
      debugPrint('BoLui: update check failed (${e.runtimeType})');
      next = _failedCheck(manual);
    }
    if (!_busy) _state.value = next;
  }

  UpdateState _failedCheck(bool manual) =>
      manual ? const UpdateFailed(UpdateError.checkFailed) : const UpdateIdle();

  /// Downloads the APK of the available update, checks it and installs it.
  Future<void> downloadAndInstall() async {
    // Only from available: a second tap while busy does nothing.
    final available = _state.value;
    if (available is! UpdateAvailable || _starting) return;
    final update = available.update;
    // Set before the first await, so two quick taps start one download.
    _starting = true;
    File? file;
    try {
      final allowed = await _installer.canInstall();
      // Later during the call: do not start.
      if (!identical(_state.value, available)) return;
      if (!allowed) {
        // If Android stops the app after the grant, the next start checks again.
        await _store.setLastCheck(0);
        try {
          await _installer.openInstallSettings();
        } catch (e) {
          debugPrint('BoLui: install settings failed (${e.runtimeType})');
        }
        _state.value = UpdateFailed(UpdateError.needsPermission, retry: update);
        return;
      }
      _state.value = UpdateDownloading(update);
      _inProgress = update;
      _starting = false;
      final dir = Directory('${(await _cacheDir()).path}/updates');
      if (dir.existsSync()) await dir.delete(recursive: true);
      await dir.create(recursive: true);
      file = File('${dir.path}/bolui-${update.versionCode}.apk');
      final String digest;
      try {
        digest = await _download(update, file);
      } catch (e) {
        debugPrint('BoLui: update download failed (${e.runtimeType})');
        _state.value = UpdateFailed(UpdateError.downloadFailed, retry: update);
        return;
      }
      // TC-UPD-01: a file with another SHA-256 never reaches the installer.
      if (digest != update.sha256) {
        _state.value = UpdateFailed(
          UpdateError.checksumMismatch,
          retry: update,
        );
        return;
      }
      _state.value = UpdateInstalling(update);
      await _installer.install(
        file.path,
        expectedPackage: await _installer.packageName(),
        expectedVersionCode: update.versionCode,
      );
    } on WrongApk {
      _state.value = UpdateFailed(UpdateError.wrongApk, retry: update);
    } catch (e) {
      debugPrint('BoLui: update failed (${e.runtimeType})');
      _state.value = UpdateFailed(UpdateError.installFailed, retry: update);
    } finally {
      _starting = false;
      // The session holds its own copy, so the file is not needed after the call.
      try {
        if (file != null && file.existsSync()) file.deleteSync();
      } catch (e) {
        debugPrint('BoLui: update file delete failed (${e.runtimeType})');
      }
      // A failure must not leave the state on downloading.
      if (_state.value is UpdateDownloading) _state.value = const UpdateIdle();
    }
  }

  /// Downloads [update] to [file] and returns the lower-case hex SHA-256.
  /// No total time limit; [noDataLimit] without data is an error.
  Future<String> _download(AvailableUpdate update, File file) async {
    final cancel = CancelToken();
    try {
      final r = await _http
          .get<ResponseBody>(
            update.apkUrl,
            cancelToken: cancel,
            options: Options(
              responseType: ResponseType.stream,
              headers: {'User-Agent': 'BoLui-Android'},
              receiveTimeout: noDataLimit,
            ),
          )
          .timeout(noDataLimit);
      if (r.statusCode != 200 || r.data == null) {
        throw HttpException('HTTP ${r.statusCode}');
      }
      final total = int.tryParse(
        r.headers.value(Headers.contentLengthHeader) ?? '',
      );
      final digestSink = _DigestSink();
      final hasher = sha256.startChunkedConversion(digestSink);
      final out = file.openWrite();
      var received = 0;
      var lastPct = -1;
      try {
        await for (final chunk in r.data!.stream.timeout(noDataLimit)) {
          received += chunk.length;
          out.add(chunk);
          hasher.add(chunk);
          if (total != null && total > 0) {
            final pct = (received * 100 ~/ total).clamp(0, 100);
            if (pct != lastPct) {
              lastPct = pct;
              _state.value = UpdateDownloading(update, progress: pct / 100);
            }
          }
        }
      } finally {
        await out.close();
      }
      hasher.close();
      if (total != null && received < total) {
        throw const HttpException('The download ended early');
      }
      return digestSink.value.toString();
    } catch (_) {
      // Closes the connection and the unread body.
      if (!cancel.isCancelled) cancel.cancel();
      rethrow;
    }
  }

  /// Closes the update UI. Available: idle. Installing: back to the update,
  /// because the confirm screen can be left with Home and then no status
  /// comes. Failed with a retry: back to the update. Other: idle.
  void later() {
    final s = _state.value;
    _state.value = switch (s) {
      UpdateInstalling() =>
        _inProgress == null
            ? const UpdateIdle()
            : UpdateAvailable(_inProgress!),
      UpdateFailed(:final retry) =>
        retry == null ? const UpdateIdle() : UpdateAvailable(retry),
      UpdateDownloading() => s,
      _ => const UpdateIdle(),
    };
  }

  void _onInstallStatus(InstallStatus status, String? message) {
    switch (status) {
      // The confirm screen is open. The next status comes after the answer.
      case InstallStatus.pendingUserAction:
        break;
      // Android stops and restarts the app.
      case InstallStatus.success:
        _state.value = const UpdateIdle();
      case InstallStatus.failure:
        debugPrint('BoLui: install failed');
        _state.value = UpdateFailed(
          UpdateError.installFailed,
          retry: _inProgress,
        );
    }
  }

  void dispose() => _state.dispose();
}

class _DigestSink implements Sink<Digest> {
  Digest? _value;

  Digest get value => _value!;

  @override
  void add(Digest data) => _value = data;

  @override
  void close() {}
}
