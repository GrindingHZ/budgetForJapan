import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/di/session.dart';
import 'package:bolui/core/network/api_client.dart';

import '../../support/fake_auth.dart';
import '../../support/harness.dart';
import 'interceptors_test.dart' show ScriptedAdapter, json;

void main() {
  test(
    'the real provider graph sends the Bearer token after sign-in (no cycle)',
    () async {
      final app = TestApp();
      addTearDown(app.close);
      final c = app.container(
        extra: [
          appVersionCodeProvider.overrideWithValue(() async => '9'),
          clerkGatewayProvider.overrideWithValue(FakeAuthGateway()),
        ],
      );
      final adapter = ScriptedAdapter((_, _) => json(200, {'ok': true}));
      c.read(apiDioProvider).httpClientAdapter = adapter;
      await c.read(apiDioProvider).get<Object?>('/health');
      await c.read(authGatewayProvider).verifyEmailCode('424242');
      await c.read(apiDioProvider).get<Object?>('/v1/me');
      expect(
        adapter.requests.first.headers.containsKey('Authorization'),
        isFalse,
      );
      final me = adapter.requests.last;
      expect(me.headers['Authorization'], 'Bearer token');
      expect(me.headers['X-App-Version'], '9');
    },
  );
}
