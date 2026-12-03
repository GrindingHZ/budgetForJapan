import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/di/app_state.dart';
import 'package:bolui/core/di/session.dart';

import '../../support/harness.dart';

void main() {
  test('BR-BG-04 tracking is read again on resume, with no shell', () async {
    final app = TestApp();
    addTearDown(app.close);
    final resumes = StreamController<void>.broadcast();
    addTearDown(resumes.close);
    final c = app.container(
      extra: [appResumesProvider.overrideWithValue(() => resumes.stream)],
    );
    app.listener.accessGranted = false;
    expect((await c.read(trackingStatusProvider.future)).isTracking, isFalse);

    // Access granted in Android settings, back in the app (onboarding).
    app.listener.accessGranted = true;
    resumes.add(null);
    await pumpEventQueue();
    expect((await c.read(trackingStatusProvider.future)).isTracking, isTrue);
  });
}
