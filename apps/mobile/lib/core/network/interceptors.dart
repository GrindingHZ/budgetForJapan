import 'dart:async';
import 'dart:developer' as developer;
import 'dart:io' show HttpDate;

import 'package:dio/dio.dart';

import '../utils/clock.dart';

/// What the network layer needs from the signed-in session (TR-AUT-01/02).
/// The auth feature implements it; core/network knows nothing else of auth.
abstract interface class ApiCredentials {
  /// A fresh Clerk session token, or null (dev session, signed out).
  /// [forceRefresh] asks the SDK for a new one (after a 401).
  Future<String?> bearerToken({bool forceRefresh = false});

  /// The X-Dev-User username of a dev session, else null (TR-AUT-02).
  String? get devUser;

  /// A second 401: sign out of online features (local data stays).
  Future<void> onUnauthorized();
}

/// No session: no auth headers.
class NoCredentials implements ApiCredentials {
  const NoCredentials();

  @override
  Future<String?> bearerToken({bool forceRefresh = false}) async => null;

  @override
  String? get devUser => null;

  @override
  Future<void> onUnauthorized() async {}
}

/// Request `extra` keys.
abstract final class ApiExtra {
  /// A POST with a client-generated id that may be sent again (TR-API-02).
  static const idempotent = 'bolui.idempotent';

  /// No auth headers (public routes such as /v1/dev/users).
  static const noAuth = 'bolui.noAuth';

  static const _authRetried = 'bolui.authRetried';
  static const _retryAttempt = 'bolui.retryAttempt';
}

/// TR-NET-08: every request sends X-App-Version (versionCode) and X-App-Env.
class AppHeadersInterceptor extends Interceptor {
  AppHeadersInterceptor({
    required Future<String> Function() versionCode,
    required this.envName,
  }) : _versionCode = versionCode;

  final Future<String> Function() _versionCode;
  final String envName;
  Future<String>? _version;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    _version ??= _versionCode().catchError((Object _) {
      _version = null;
      return '0';
    });
    options.headers['X-App-Version'] = await _version!;
    options.headers['X-App-Env'] = envName;
    handler.next(options);
  }
}

/// TR-AUT-01: a fresh token per request (`Authorization: Bearer`). On 401 it
/// refreshes once and retries once; a second 401 calls
/// [ApiCredentials.onUnauthorized]. TR-AUT-02: a dev session sends X-Dev-User.
class AuthInterceptor extends Interceptor {
  AuthInterceptor(this._credentials, this._dio);

  final ApiCredentials Function() _credentials;
  final Dio Function() _dio;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (options.extra[ApiExtra.noAuth] == true) return handler.next(options);
    final c = _credentials();
    final dev = c.devUser;
    if (dev != null) {
      options.headers['X-Dev-User'] = dev;
    } else {
      try {
        final token = await c.bearerToken();
        if (token != null) options.headers['Authorization'] = 'Bearer $token';
      } catch (_) {
        // No token: the server answers 401 and onError handles it.
      }
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final options = err.requestOptions;
    if (err.response?.statusCode != 401 ||
        options.extra[ApiExtra.noAuth] == true) {
      return handler.next(err);
    }
    final c = _credentials();
    if (options.extra[ApiExtra._authRetried] == true) {
      await c.onUnauthorized();
      return handler.next(err);
    }
    options.extra[ApiExtra._authRetried] = true;
    try {
      if (c.devUser == null) {
        final token = await c.bearerToken(forceRefresh: true);
        if (token == null) {
          await c.onUnauthorized();
          return handler.next(err);
        }
        options.headers['Authorization'] = 'Bearer $token';
      }
      final response = await _dio().fetch<dynamic>(options);
      handler.resolve(response);
    } on DioException catch (e) {
      // The retry ran through the interceptors again, which already handled
      // a second 401 (onUnauthorized).
      handler.next(e);
    } catch (_) {
      await c.onUnauthorized();
      handler.next(err);
    }
  }
}

/// TR-NET-09: only safe requests are retried — GET/HEAD and requests marked
/// [ApiExtra.idempotent] — after a lost connection, a timeout or a 502/503/504,
/// with waits of 1, 2 and 4 s.
class RetryInterceptor extends Interceptor {
  RetryInterceptor(
    this._dio, {
    this.delays = const [
      Duration(seconds: 1),
      Duration(seconds: 2),
      Duration(seconds: 4),
    ],
    Future<void> Function(Duration)? wait,
  }) : _wait = wait ?? Future<void>.delayed;

  final Dio Function() _dio;
  final List<Duration> delays;
  final Future<void> Function(Duration) _wait;

  static bool isSafe(RequestOptions o) {
    final m = o.method.toUpperCase();
    return m == 'GET' || m == 'HEAD' || o.extra[ApiExtra.idempotent] == true;
  }

  static bool isRetryable(DioException e) => switch (e.type) {
    DioExceptionType.connectionTimeout ||
    DioExceptionType.sendTimeout ||
    DioExceptionType.receiveTimeout ||
    DioExceptionType.connectionError => true,
    DioExceptionType.badResponse => const {
      502,
      503,
      504,
    }.contains(e.response?.statusCode),
    _ => false,
  };

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final o = err.requestOptions;
    final attempt = (o.extra[ApiExtra._retryAttempt] as int?) ?? 0;
    if (!isSafe(o) || !isRetryable(err) || attempt >= delays.length) {
      return handler.next(err);
    }
    await _wait(delays[attempt]);
    o.extra[ApiExtra._retryAttempt] = attempt + 1;
    try {
      handler.resolve(await _dio().fetch<dynamic>(o));
    } on DioException catch (e) {
      handler.next(e);
    }
  }
}

/// TR-NET-08 / TR-NET-10: reads server signals from every response — 426
/// UPGRADE_REQUIRED ("Update the app to keep syncing") and the `Date` header
/// (clock-skew warning when it differs by more than 5 minutes).
class ServerSignalsInterceptor extends Interceptor {
  ServerSignalsInterceptor({
    required this.clock,
    required this.onUpgradeRequired,
    required this.onClockSkew,
    this.maxSkew = const Duration(minutes: 5),
  });

  final Clock clock;
  final void Function() onUpgradeRequired;

  /// Called with true when the phone clock is off, false when it is fine.
  final void Function(bool skewed) onClockSkew;
  final Duration maxSkew;

  void _read(Response<dynamic>? r) {
    if (r == null) return;
    if (r.statusCode == 426) onUpgradeRequired();
    final date = r.headers.value('date');
    if (date == null) return;
    try {
      final server = HttpDate.parse(date);
      final diff = server.difference(clock.now()).abs();
      onClockSkew(diff > maxSkew);
    } catch (_) {}
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    _read(response);
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    _read(err.response);
    handler.next(err);
  }
}

/// Logs method, path, status and time only: never bodies or headers (12.1,
/// BR-PRV-03: raw notification text and tokens stay out of logs).
class SafeLogInterceptor extends Interceptor {
  SafeLogInterceptor({void Function(String)? log})
    : _log = log ?? ((m) => developer.log(m, name: 'api'));

  final void Function(String) _log;
  static const _started = 'bolui.started';

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.extra[_started] = DateTime.now().millisecondsSinceEpoch;
    handler.next(options);
  }

  String _line(RequestOptions o, Object status) {
    final t0 = o.extra[_started] as int?;
    final ms = t0 == null ? '?' : DateTime.now().millisecondsSinceEpoch - t0;
    return '${o.method} ${o.uri.path} → $status (${ms}ms)';
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    _log(_line(response.requestOptions, response.statusCode ?? '?'));
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    _log(_line(err.requestOptions, err.response?.statusCode ?? err.type.name));
    handler.next(err);
  }
}
