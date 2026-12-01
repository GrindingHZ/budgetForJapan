import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Native CaptureEngine runs `DartEntrypoint(bundle, "captureMain")`, which the
/// engine resolves only in the root library (lib/main.dart). Without it the
/// headless engine fails with "Could not resolve main entrypoint function" and
/// every captured notification stays at "Processing" (TR-CAP-01/02, 12.3).
void main() {
  test('lib/main.dart declares a vm:entry-point captureMain', () {
    final source = File('lib/main.dart').readAsStringSync();
    expect(
      RegExp(
        r"@pragma\('vm:entry-point'\)\s*Future<void> captureMain\(\)",
      ).hasMatch(source),
      isTrue,
    );
  });

  test('the native engine starts the entry point by that name', () {
    final kotlin = File(
      'android/app/src/main/kotlin/my/bolui/app/listener/CaptureEngine.kt',
    ).readAsStringSync();
    expect(kotlin, contains('"captureMain"'));
  });
}
