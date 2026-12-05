import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/di/session.dart';
import 'package:bolui/core/di/social.dart';
import 'package:bolui/core/error/failure.dart';
import 'package:bolui/core/media/photo_cropper.dart';
import 'package:bolui/core/widgets/page_parts.dart';
import 'package:bolui/features/auth/presentation/providers/session_controller.dart';
import 'package:bolui/features/posts/domain/entities/post.dart';
import 'package:bolui/features/posts/domain/repositories/posts_repository.dart';
import 'package:bolui/features/settings/presentation/screens/me_screen.dart';

import '../../support/fake_auth.dart';
import '../../support/fake_social.dart';
import '../../support/harness.dart';

/// Loads and encodes nothing: records the path and can be held or fail.
class _Processor implements PhotoProcessor {
  final avatars = <String>[];
  Completer<void>? gate;
  Failure? fail;

  @override
  Future<Uint8List> load(String path) async {
    avatars.add(path);
    return Uint8List.fromList([9]);
  }

  @override
  Future<PreparedPhoto> encode(PreparedPhoto crop) async {
    await gate?.future;
    final f = fail;
    if (f != null) throw f;
    return PreparedPhoto(
      bytes: crop.bytes,
      contentType: 'image/jpeg',
      width: crop.width,
      height: crop.height,
    );
  }
}

void main() {
  late FakeAccountRepository account;
  late SocialFakes social;
  late _Processor processor;
  final picks = <bool>[];
  final crops = <List<CropShape>>[];
  String? picked;
  var cancelCrop = false;

  setUp(() {
    account = FakeAccountRepository(
      testMe(username: 'meiling', needsConsent: false),
    );
    social = SocialFakes();
    processor = _Processor();
    picks.clear();
    crops.clear();
    picked = '/tmp/picked.jpg';
    cancelCrop = false;
  });

  List<Override> overrides() => [
    authGatewayProvider.overrideWithValue(FakeAuthGateway()),
    accountRepositoryProvider.overrideWithValue(account),
    sessionHooksProvider.overrideWithValue(RecordingHooks()),
    photoUploaderProvider.overrideWithValue(social.uploader),
    photoProcessorProvider.overrideWithValue(processor),
    photoPickProvider.overrideWithValue(({required bool camera}) async {
      picks.add(camera);
      return picked;
    }),
    photoCropProvider.overrideWithValue((context, bytes, shapes) async {
      crops.add(shapes);
      if (cancelCrop) return null;
      return const PreparedPhoto(
        bytes: [1, 2, 3],
        contentType: 'image/png',
        width: 512,
        height: 512,
      );
    }),
  ];

  /// Me, signed in through the real session (so a saved photo reaches the
  /// header the way it does in the app).
  Future<void> pumpMe(WidgetTester tester, TestApp app) async {
    await app.pump(tester, const MeScreen(), extra: overrides());
    final c = ProviderScope.containerOf(tester.element(find.byType(MeScreen)));
    while (c.read(sessionControllerProvider).stage == SessionStage.loading) {
      await tester.pump();
    }
    await c.read(sessionControllerProvider.notifier).verifyEmailCode('424242');
    await tester.pumpAndSettle();
  }

  String? headerPhoto(WidgetTester tester) => tester
      .widget<ProfileAvatar>(
        find.descendant(
          of: find.byKey(const Key('me-avatar')),
          matching: find.byType(ProfileAvatar),
        ),
      )
      .photoUrl;

  Future<void> openSheet(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('me-avatar')));
    await tester.pumpAndSettle();
  }

  appTest('the avatar opens Choose and Take; Remove only with a photo', (
    tester,
    app,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpMe(tester, app);
    expect(
      find.bySemanticsLabel(RegExp('Change profile photo')),
      findsOneWidget,
    );
    await openSheet(tester);
    expect(find.text('Profile photo'), findsOneWidget);
    expect(find.byKey(const Key('profile-photo-choose')), findsOneWidget);
    expect(find.byKey(const Key('profile-photo-take')), findsOneWidget);
    expect(find.byKey(const Key('profile-photo-remove')), findsNothing);
    semantics.dispose();
  });

  appTest('Choose photo: square it, upload, save; the header shows it', (
    tester,
    app,
  ) async {
    await pumpMe(tester, app);
    expect(headerPhoto(tester), isNull);
    await openSheet(tester);
    await tester.tap(find.byKey(const Key('profile-photo-choose')));
    await tester.pumpAndSettle();

    expect(picks, [false]);
    expect(processor.avatars, ['/tmp/picked.jpg']);
    expect(crops, [
      [CropShape.avatar],
    ]);
    expect(account.avatarCalls, ['ticket', 'set:avatars/user-1/a1.jpg']);
    expect(social.uploader.uploads, ['avatars/user-1/a1.jpg']);
    expect(headerPhoto(tester), 'https://storage.test/avatars/user-1/a1.jpg');
    expect(find.text('Profile photo updated'), findsOneWidget);

    // With a photo, the sheet offers View, which opens it full screen.
    await tester.pump(const Duration(seconds: 5));
    await openSheet(tester);
    await tester.tap(find.byKey(const Key('profile-photo-view')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('photo-viewer')), findsOneWidget);
    await tester.tap(find.byKey(const Key('photo-viewer-close')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('photo-viewer')), findsNothing);

    // And Remove; it goes back to initials.
    await openSheet(tester);
    await tester.tap(find.byKey(const Key('profile-photo-remove')));
    await tester.pumpAndSettle();
    expect(account.avatarCalls.last, 'remove');
    expect(headerPhoto(tester), isNull);
    expect(find.text('Profile photo removed'), findsOneWidget);
  });

  appTest('Take photo uses the camera; a cancelled pick changes nothing', (
    tester,
    app,
  ) async {
    picked = null;
    await pumpMe(tester, app);
    await openSheet(tester);
    await tester.tap(find.byKey(const Key('profile-photo-take')));
    await tester.pumpAndSettle();
    expect(picks, [true]);
    expect(processor.avatars, isEmpty);
    expect(account.avatarCalls, isEmpty);
  });

  appTest('a cancelled crop changes nothing', (tester, app) async {
    cancelCrop = true;
    await pumpMe(tester, app);
    await openSheet(tester);
    await tester.tap(find.byKey(const Key('profile-photo-choose')));
    await tester.pumpAndSettle();
    expect(crops, hasLength(1));
    expect(account.avatarCalls, isEmpty);
    expect(find.byKey(const Key('me-avatar-busy')), findsNothing);
    expect(find.text('Profile photo updated'), findsNothing);
  });

  appTest('progress shows on the avatar while the photo uploads', (
    tester,
    app,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpMe(tester, app);
    final gate = processor.gate = Completer<void>();
    await openSheet(tester);
    await tester.tap(find.byKey(const Key('profile-photo-choose')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('me-avatar-busy')), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp('Uploading your photo')),
      findsOneWidget,
    );
    // Taps while busy do nothing.
    await tester.tap(find.byKey(const Key('me-avatar')));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('profile-photo-choose')), findsNothing);
    gate.complete();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('me-avatar-busy')), findsNothing);
    expect(headerPhoto(tester), isNotNull);
    semantics.dispose();
  });

  appTest('errors read like the other social errors', (tester, app) async {
    await pumpMe(tester, app);

    processor.fail = const ValidationFailure('photoTooLarge');
    await openSheet(tester);
    await tester.tap(find.byKey(const Key('profile-photo-choose')));
    await tester.pumpAndSettle();
    expect(find.text('The photo is over 5 MB. Pick a smaller one.'), findsOne);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    processor.fail = null;
    social.uploader.fail['upload'] = const ApiFailure(
      'NoSuchBucket',
      statusCode: 404,
    );
    await openSheet(tester);
    await tester.tap(find.byKey(const Key('profile-photo-choose')));
    await tester.pumpAndSettle();
    expect(
      find.text("The photo couldn't be uploaded. Try again."),
      findsOneWidget,
    );
    expect(account.avatarCalls, ['ticket']);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    social.uploader.fail.clear();
    account.avatarFails = const NetworkFailure('offline');
    await openSheet(tester);
    await tester.tap(find.byKey(const Key('profile-photo-choose')));
    await tester.pumpAndSettle();
    expect(find.textContaining('connection'), findsOneWidget);
    expect(headerPhoto(tester), isNull);
  });
}
