import 'dart:convert';
import 'dart:io' show HttpDate;
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/error/failure.dart';
import 'package:bolui/core/network/api_client.dart';
import 'package:bolui/core/network/api_paths.dart';
import 'package:bolui/core/utils/clock.dart';

/// Answers each request with [handler] (null → connection error).
class ScriptedAdapter implements HttpClientAdapter {
  ScriptedAdapter(this.handler);

  final ResponseBody? Function(RequestOptions o, int n) handler;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final r = handler(options, requests.length);
    if (r == null) {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'test',
      );
    }
    return r;
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody json(int status, Object body, {DateTime? date}) =>
    ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
        'date': ?(date == null ? null : [HttpDate.format(date)]),
      },
    );

ResponseBody error(int status, String code) => json(status, {
  'error': {'code': code, 'message': 'server text', 'details': {}},
});

class FakeCredentials implements ApiCredentials {
  FakeCredentials({this.dev});

  String? dev;
  var tokens = <String>['t1', 't2', 't3'];
  final forced = <bool>[];
  int unauthorized = 0;

  @override
  Future<String?> bearerToken({bool forceRefresh = false}) async {
    forced.add(forceRefresh);
    if (forceRefresh && tokens.length > 1) tokens = tokens.sublist(1);
    return tokens.first;
  }

  @override
  String? get devUser => dev;

  @override
  Future<void> onUnauthorized() async => unauthorized++;
}

void main() {
  final now = DateTime.utc(2026, 11, 30, 4);
  late FakeCredentials creds;
  late List<Duration> waited;
  late bool upgrade;
  late bool? skew;

  Dio make(ScriptedAdapter adapter) => buildApiDio(
    baseUrl: 'http://api.test',
    envName: 'dev',
    clock: FixedClock(now),
    versionCode: () async => '42',
    credentials: () => creds,
    onUpgradeRequired: () => upgrade = true,
    onClockSkew: (v) => skew = v,
    adapter: adapter,
    retryWait: (d) async => waited.add(d),
    log: (_) {},
  );

  setUp(() {
    creds = FakeCredentials();
    waited = [];
    upgrade = false;
    skew = null;
  });

  test(
    'TR-NET-08 / TR-AUT-01 headers: X-App-Version, X-App-Env, Bearer token',
    () async {
      final a = ScriptedAdapter((_, _) => json(200, {'ok': true}));
      await make(a).get<Object?>('/v1/me');
      final h = a.requests.single.headers;
      expect(h['X-App-Version'], '42');
      expect(h['X-App-Env'], 'dev');
      expect(h['Authorization'], 'Bearer t1');
      expect(h.containsKey('X-Dev-User'), isFalse);
      expect(a.requests.single.connectTimeout, ApiTimeouts.connect);
      expect(a.requests.single.receiveTimeout, ApiTimeouts.receive);
    },
  );

  test('TR-AUT-02 a dev session sends X-Dev-User and no token', () async {
    creds.dev = 'meiling';
    final a = ScriptedAdapter((_, _) => json(200, {}));
    await make(a).get<Object?>('/v1/me');
    expect(a.requests.single.headers['X-Dev-User'], 'meiling');
    expect(a.requests.single.headers.containsKey('Authorization'), isFalse);
  });

  test('TR-AUT-01 401 → refresh once and retry once', () async {
    final a = ScriptedAdapter(
      (_, n) => n == 1 ? error(401, 'UNAUTHENTICATED') : json(200, {'ok': 1}),
    );
    final r = await make(a).get<Map<String, Object?>>('/v1/me');
    expect(r.data, {'ok': 1});
    expect(a.requests, hasLength(2));
    expect(a.requests.last.headers['Authorization'], 'Bearer t2');
    expect(creds.forced, contains(true));
    expect(creds.unauthorized, 0);
  });

  test('TR-AUT-01 a second 401 signs out of online features', () async {
    final a = ScriptedAdapter((_, _) => error(401, 'UNAUTHENTICATED'));
    final f = await guardApi(
      () => make(a).get<Object?>('/v1/me'),
    ).then<Object?>((_) => null, onError: (Object e) => e);
    expect(
      f,
      isA<ApiFailure>().having((x) => x.code, 'code', 'UNAUTHENTICATED'),
    );
    expect(a.requests, hasLength(2));
    expect(creds.unauthorized, 1);
  });

  test('TR-NET-08 426 sets the app-wide update state', () async {
    final a = ScriptedAdapter((_, _) => error(426, 'UPGRADE_REQUIRED'));
    await expectLater(
      guardApi(() => make(a).get<Object?>('/v1/me')),
      throwsA(
        isA<ApiFailure>().having((x) => x.code, 'code', 'UPGRADE_REQUIRED'),
      ),
    );
    expect(upgrade, isTrue);
  });

  test(
    'TR-NET-10 a Date more than 5 min off shows the clock warning',
    () async {
      var date = now.add(const Duration(minutes: 6));
      final a = ScriptedAdapter((_, _) => json(200, {}, date: date));
      final dio = make(a);
      await dio.get<Object?>('/health');
      expect(skew, isTrue);
      date = now.add(const Duration(minutes: 4));
      await dio.get<Object?>('/health');
      expect(skew, isFalse);
    },
  );

  test(
    'TR-NET-09 GET is retried after 1, 2, 4 s, then fails as NetworkFailure',
    () async {
      final a = ScriptedAdapter((_, _) => null);
      await expectLater(
        guardApi(() => make(a).get<Object?>('/v1/sync/pull')),
        throwsA(isA<NetworkFailure>()),
      );
      expect(a.requests, hasLength(4));
      expect(waited, const [
        Duration(seconds: 1),
        Duration(seconds: 2),
        Duration(seconds: 4),
      ]);
    },
  );

  test('TR-NET-09 a 503 GET is retried and can succeed', () async {
    final a = ScriptedAdapter(
      (_, n) => n < 3 ? error(503, 'UPSTREAM_UNAVAILABLE') : json(200, {}),
    );
    await make(a).get<Object?>('/v1/me');
    expect(a.requests, hasLength(3));
  });

  test(
    'TR-NET-09 a plain POST is not retried; an idempotent POST is',
    () async {
      final plain = ScriptedAdapter((_, _) => null);
      await expectLater(
        guardApi(() => make(plain).post<Object?>('/v1/posts', data: {})),
        throwsA(isA<NetworkFailure>()),
      );
      expect(plain.requests, hasLength(1));

      final idem = ScriptedAdapter((_, n) => n == 1 ? null : json(200, {}));
      await make(idem).post<Object?>(
        ApiEndpoints.syncPush.path(),
        data: {},
        options: Options(extra: {ApiExtra.idempotent: true}),
      );
      expect(idem.requests, hasLength(2));
    },
  );

  test(
    'TR-API-04 errors map codes, never messages; unknown bodies by status',
    () async {
      final a = ScriptedAdapter(
        (o, _) => o.path == '/a'
            ? error(409, 'USERNAME_TAKEN')
            : ResponseBody.fromString('<html>bad gateway</html>', 502),
      );
      final dio = make(a);
      final e1 = await guardApi(
        () => dio.patch<Object?>('/a'),
      ).then<Object?>((_) => null, onError: (Object e) => e);
      expect(
        e1,
        isA<ApiFailure>().having((x) => x.code, 'code', 'USERNAME_TAKEN'),
      );
      expect((e1! as ApiFailure).statusCode, 409);
      final e2 = await guardApi(
        () => dio.patch<Object?>('/b'),
      ).then<Object?>((_) => null, onError: (Object e) => e);
      expect(e2, isA<ApiFailure>().having((x) => x.code, 'code', 'INTERNAL'));
    },
  );

  test('logging carries no bodies or headers', () async {
    final lines = <String>[];
    final a = ScriptedAdapter(
      (_, _) => json(200, {'rawNotificationText': 'SECRET'}),
    );
    final dio = buildApiDio(
      baseUrl: 'http://api.test',
      envName: 'dev',
      clock: FixedClock(now),
      versionCode: () async => '1',
      credentials: () => creds,
      onUpgradeRequired: () {},
      onClockSkew: (_) {},
      adapter: a,
      log: lines.add,
    );
    await dio.post<Object?>('/v1/sync/push', data: {'x': 'SECRET'});
    expect(lines.single, startsWith('POST /v1/sync/push → 200'));
    expect(lines.join(), isNot(contains('SECRET')));
    expect(lines.join(), isNot(contains('Bearer')));
  });

  test('ApiEndpoint fills and encodes path parameters', () {
    expect(
      ApiEndpoints.putDevice.path({'deviceId': 'a b'}),
      '/v1/devices/a%20b',
    );
    expect(() => ApiEndpoints.putDevice.path(), throwsArgumentError);
  });
}
