import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../config/env.dart';
import '../di/providers.dart';
import '../di/session.dart';
import '../utils/clock.dart';
import 'interceptors.dart';

export 'api_error.dart';
export 'interceptors.dart' show ApiCredentials, ApiExtra;

/// TR-NET-09 timeouts.
abstract final class ApiTimeouts {
  static const connect = Duration(seconds: 10);
  static const receive = Duration(seconds: 30);

  /// Photo uploads (pass as `Options(sendTimeout:, receiveTimeout:)`).
  static const upload = Duration(seconds: 60);

  /// Work that waits for the AI, such as writing an insight now.
  static const ai = Duration(minutes: 3);
}

/// The versionCode sent as X-App-Version (package_info_plus buildNumber).
final appVersionCodeProvider = Provider<Future<String> Function()>(
  (ref) => () async {
    final info = await PackageInfo.fromPlatform();
    return info.buildNumber.isEmpty ? '0' : info.buildNumber;
  },
);

/// TR-NET-08: the server answered 426 UPGRADE_REQUIRED. The app shows
/// "Update the app to keep syncing" and sync stops until the next start.
final upgradeRequiredProvider = NotifierProvider<FlagNotifier, bool>(
  FlagNotifier.new,
);

/// TR-NET-10: the phone clock differs from the API `Date` by more than 5 min.
final clockSkewProvider = NotifierProvider<FlagNotifier, bool>(
  FlagNotifier.new,
);

class FlagNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool v) {
    if (state != v) state = v;
  }
}

/// Builds the API dio (TR-NET-01: base URL from [Env]). Tests call it with a
/// mock adapter.
Dio buildApiDio({
  required String baseUrl,
  required String envName,
  required Clock clock,
  required Future<String> Function() versionCode,
  required ApiCredentials Function() credentials,
  required void Function() onUpgradeRequired,
  required void Function(bool) onClockSkew,
  HttpClientAdapter? adapter,
  Future<void> Function(Duration)? retryWait,
  List<Duration>? retryDelays,
  void Function(String)? log,
}) {
  final dio = Dio(
    BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: ApiTimeouts.connect,
      receiveTimeout: ApiTimeouts.receive,
      sendTimeout: ApiTimeouts.receive,
      contentType: Headers.jsonContentType,
      responseType: ResponseType.json,
    ),
  );
  if (adapter != null) dio.httpClientAdapter = adapter;
  dio.interceptors.addAll([
    AppHeadersInterceptor(versionCode: versionCode, envName: envName),
    AuthInterceptor(credentials, () => dio),
    ServerSignalsInterceptor(
      clock: clock,
      onUpgradeRequired: onUpgradeRequired,
      onClockSkew: onClockSkew,
    ),
    RetryInterceptor(
      () => dio,
      wait: retryWait,
      delays:
          retryDelays ??
          const [
            Duration(seconds: 1),
            Duration(seconds: 2),
            Duration(seconds: 4),
          ],
    ),
    SafeLogInterceptor(log: log),
  ]);
  return dio;
}

/// The one dio of the app for the BoLui API (spec 12.8). Feature datasources
/// (`data/datasources/remote/`) take it and wrap calls in `guardApi`, which
/// turns errors into `ApiFailure(code)` / `NetworkFailure`.
final Provider<Dio> apiDioProvider = Provider<Dio>((ref) {
  final dio = buildApiDio(
    baseUrl: Env.apiBaseUrl,
    envName: Env.envName,
    clock: ref.watch(clockProvider),
    versionCode: ref.watch(appVersionCodeProvider),
    credentials: () => ref.read(apiCredentialsProvider),
    onUpgradeRequired: () =>
        ref.read(upgradeRequiredProvider.notifier).set(true),
    onClockSkew: (v) => ref.read(clockSkewProvider.notifier).set(v),
  );
  ref.onDispose(dio.close);
  return dio;
});
