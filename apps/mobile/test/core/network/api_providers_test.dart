import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/di/session.dart';
import 'package:bolui/core/network/api_client.dart';

import '../../support/harness.dart';
import 'interceptors_test.dart' show ScriptedAdapter, json;

void main() {
  test(
    'the real provider graph sends X-Dev-User after a dev sign-in (no cycle)',
    () async {
      final app = TestApp();
      addTearDown(app.close);
      final c = app.container(
        extra: [appVersionCodeProvider.overrideWithValue(() async => '9')],
      );
      final adapter = ScriptedAdapter(
        (o, _) => o.path.endsWith('/v1/dev/users')
            ? json(200, {
                'items': [
                  {'username': 'meiling', 'displayName': 'Mei Ling'},
                ],
              })
            : json(200, {'ok': true}),
      );
      c.read(apiDioProvider).httpClientAdapter = adapter;
      final gateway = c.read(authGatewayProvider);
      expect((await gateway.devUsers()).single.username, 'meiling');
      await gateway.signInAsDevUser('meiling');
      await c.read(apiDioProvider).get<Object?>('/v1/me');
      final me = adapter.requests.last;
      expect(me.headers['X-Dev-User'], 'meiling');
      expect(me.headers['X-App-Version'], '9');
      expect(adapter.requests.first.headers.containsKey('X-Dev-User'), isFalse);
    },
  );
}
