import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/di/ai_reading.dart';
import 'package:bolui/core/di/session.dart';
import 'package:bolui/core/di/suggestions.dart';
import 'package:bolui/features/auth/data/repositories/prefs_session_store.dart';
import 'package:bolui/features/auth/domain/entities/auth_session.dart';
import 'package:bolui/features/capture/data/services/background_ai_reading.dart';
import 'package:bolui/features/capture/domain/usecases/ai_reading_drain.dart';
import 'package:bolui/features/suggestions/data/services/lookup_gate.dart';

import '../../../support/fake_auth.dart';
import '../../../support/harness.dart';
import '../../../support/seed.dart';
import 'ai_reading_drain_test.dart' show FakeExtractApi, tngReading, tngText;

Future<bool> _yes() async => true;

/// BR-AIX-06: the workmanager task after a capture.
void main() {
  late TestApp app;
  late FakeExtractApi api;

  setUp(() {
    app = TestApp();
    api = FakeExtractApi()
      ..answer = (items) async => {for (final i in items) i.id: tngReading};
  });
  tearDown(() => app.close());

  Future<AiDrainOutcome> run() => runBackgroundAiReading(
    makeContainer: () => ProviderContainer(
      overrides: [
        ...app.overrides,
        captureExtractApiProvider.overrideWithValue(api),
        lookupGateProvider.overrideWithValue(
          const CallbackLookupGate(signedIn: _yes, online: _yes),
        ),
        authGatewayProvider.overrideWithValue(
          FakeAuthGateway(
            restored: const AuthSession(
              method: AuthMethod.clerk,
              subject: 'clerk_1',
            ),
          ),
        ),
      ],
    ),
  );

  Future<void> signIn({bool consent = true}) async {
    final store = PrefsSessionStore(app.prefs);
    await store.setSignedIn(true);
    await store.setCachedMe(
      testMe(displayName: 'Zein Henson', needsConsent: !consent),
    );
  }

  Future<void> card() => seedCard(
    app.db,
    'w1',
    type: 'received',
    pkg: 'my.com.tngdigital.ewallet',
    text: tngText,
    aiStatus: 'pending',
  );

  test('nothing waiting: done after one query', () async {
    await signIn();
    expect(await run(), AiDrainOutcome.nothing);
    expect(api.sent, isEmpty);
  });

  test('signed out: nothing is sent', () async {
    await card();
    expect(await run(), AiDrainOutcome.gateClosed);
    expect(api.sent, isEmpty);
  });

  test('signed in without consent: nothing is sent', () async {
    await card();
    await signIn(consent: false);
    expect(await run(), AiDrainOutcome.gateClosed);
    expect(api.sent, isEmpty);
  });

  test('signed in: sends with the profile name as [ME] and stores', () async {
    await card();
    await signIn();
    expect(await run(), AiDrainOutcome.sent);
    expect(
      api.sent.single.single.text,
      'RM 0.10 received from TANING MARIO for [ME]',
    );
    final row = await app.db.select(app.db.pendingPayments).getSingle();
    expect(row.aiStatus, 'done');
  });
}
