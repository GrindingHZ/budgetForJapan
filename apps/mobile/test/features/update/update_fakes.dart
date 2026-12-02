import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:bolui/features/update/data/services/update_installer.dart';

/// A fake native installer (port of Koban FakeUpdateInstaller).
class FakeUpdateInstaller implements UpdateInstaller {
  FakeUpdateInstaller({this.code = 6, this.allowed = true});

  final int code;
  bool allowed;
  String package = 'my.bolui.app.dev';

  /// When set, [canInstall] answers when the test completes it.
  Completer<bool>? canInstallGate;

  /// An error that [install] throws. Null means success.
  Object? installError;

  /// Each call to [install]: path, expected package, version code, file size
  /// (-1 when there is no file).
  final installs = <(String, String, int, int)>[];
  var openedSettings = 0;
  void Function(InstallStatus, String?)? _handler;

  @override
  Future<int> versionCode() async => code;

  @override
  Future<String> packageName() async => package;

  @override
  Future<bool> canInstall() async => canInstallGate?.future ?? allowed;

  @override
  Future<void> openInstallSettings() async => openedSettings++;

  @override
  Future<void> install(
    String path, {
    required String expectedPackage,
    required int expectedVersionCode,
  }) async {
    final f = File(path);
    installs.add((
      path,
      expectedPackage,
      expectedVersionCode,
      f.existsSync() ? f.lengthSync() : -1,
    ));
    if (installError != null) throw installError!;
  }

  @override
  void onStatus(void Function(InstallStatus, String?) handler) =>
      _handler = handler;

  void emit(InstallStatus status, [String? message]) =>
      _handler!(status, message);
}

/// One answer of [FakeHttp].
class FakeAnswer {
  FakeAnswer(this.status, this.chunks, {this.contentLength});

  FakeAnswer.text(String body, [int status = 200])
    : this(status, [
        utf8.encode(body),
      ], contentLength: utf8.encode(body).length);

  final int status;
  final List<List<int>> chunks;
  final int? contentLength;
}

/// A dio adapter that answers from [answer] and records each request.
class FakeHttp implements HttpClientAdapter {
  FakeHttp(this.answer);

  Future<FakeAnswer> Function(RequestOptions o) answer;
  final requests = <RequestOptions>[];

  Dio dio() => Dio()..httpClientAdapter = this;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final a = await answer(options);
    return ResponseBody(
      Stream.fromIterable(a.chunks.map(Uint8List.fromList)),
      a.status,
      headers: {
        if (a.contentLength != null)
          Headers.contentLengthHeader: ['${a.contentLength}'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

/// The APK bytes of the tests and their SHA-256.
final apkBytes = utf8.encode('12345');
final apkSha = sha256.convert(apkBytes).toString();

String manifest({
  int versionCode = 7,
  String versionName = '0.7.0',
  String apkUrl =
      'https://github.com/GrindingHZ/budgetForJapan/releases/download/mobile-v0.7.0/bolui-0.7.0.apk',
  String? sha,
  String notes = 'Fixes',
}) => jsonEncode({
  'versionCode': versionCode,
  'versionName': versionName,
  'apkUrl': apkUrl,
  'sha256': sha ?? apkSha,
  'notes': notes,
});
