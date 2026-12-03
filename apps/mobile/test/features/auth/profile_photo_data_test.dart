import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/error/failure.dart';
import 'package:bolui/core/network/social_json.dart';
import 'package:bolui/core/widgets/user_avatar.dart';
import 'package:bolui/features/auth/data/datasources/remote/account_remote.dart';
import 'package:bolui/features/auth/data/models/me_dto.dart';
import 'package:bolui/features/auth/data/repositories/account_repository_impl.dart';
import 'package:bolui/features/auth/domain/usecases/change_profile_photo.dart';
import 'package:bolui/features/posts/data/services/photo_processor_impl.dart';
import 'package:bolui/features/posts/domain/entities/post.dart';
import 'package:bolui/features/posts/domain/rules/share_rules.dart';
import 'package:bolui/features/posts/domain/usecases/share_payment.dart';

import '../../support/api_spy.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_social.dart';
import '../../support/harness.dart';

Map<String, Object?> meJson({String? avatarUrl}) => {
  'id': 'user-1',
  'username': 'meiling',
  'displayName': 'Mei Ling',
  'email': 'mei@example.com',
  'usernameChangeAllowedAt': null,
  'consentVersion': '1',
  'currentConsentVersion': '1',
  'needsUsername': false,
  'needsConsent': false,
  'friendCode': 'K7Q2MZ9D',
  'avatarUrl': avatarUrl,
  'status': 'active',
};

const _photo = PreparedPhoto(
  bytes: [1, 2, 3],
  contentType: 'image/jpeg',
  width: 512,
  height: 512,
);

/// A [w] x [h] PNG: left half red, right half blue.
Future<Uint8List> _png(int w, int h) async {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder)
    ..drawRect(
      ui.Rect.fromLTWH(0, 0, w / 2, h.toDouble()),
      ui.Paint()..color = const ui.Color(0xFFFF0000),
    )
    ..drawRect(
      ui.Rect.fromLTWH(w / 2, 0, w / 2, h.toDouble()),
      ui.Paint()..color = const ui.Color(0xFF0000FF),
    );
  final image = await recorder.endRecording().toImage(w, h);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  return data!.buffer.asUint8List();
}

void main() {
  group('the profile photo routes', () {
    late ApiSpy spy;
    late AccountRepositoryImpl repo;
    setUp(() {
      spy = ApiSpy();
      repo = AccountRepositoryImpl(AccountRemote(spy.dio()));
    });

    test(
      'POST /v1/media/avatar → ticket; PUT and DELETE /v1/me/avatar',
      () async {
        spy.respond = (_) => const ApiAnswer(201, {
          'key': 'avatars/user-1/a.jpg',
          'url': 'https://storage.test/upload/a.jpg?sig',
          'method': 'PUT',
          'headers': {'Content-Type': 'image/jpeg'},
          'expiresAt': '2026-11-30T05:00:00.000Z',
        });
        final t = await repo.requestAvatarUpload(
          contentType: 'image/jpeg',
          sizeBytes: 3,
        );
        expect('${spy.last.method} ${spy.last.path}', 'POST /v1/media/avatar');
        expect(spy.last.json, {'contentType': 'image/jpeg', 'sizeBytes': 3});
        expect(t.key, 'avatars/user-1/a.jpg');
        expect(t.headers, {'Content-Type': 'image/jpeg'});
        expect(t.expiresAt, DateTime.utc(2026, 11, 30, 5));

        spy.respond = (_) => ApiAnswer.ok(meJson(avatarUrl: 'https://s/a.jpg'));
        final me = await repo.setAvatar('avatars/user-1/a.jpg');
        expect('${spy.last.method} ${spy.last.path}', 'PUT /v1/me/avatar');
        expect(spy.last.json, {'photoKey': 'avatars/user-1/a.jpg'});
        expect(me.avatarUrl, 'https://s/a.jpg');

        spy.respond = (_) => ApiAnswer.ok(meJson());
        final gone = await repo.removeAvatar();
        expect('${spy.last.method} ${spy.last.path}', 'DELETE /v1/me/avatar');
        expect(gone.avatarUrl, isNull);

        spy.respond = (_) => ApiAnswer.error(413, 'PAYLOAD_TOO_LARGE');
        await expectLater(
          repo.requestAvatarUpload(
            contentType: 'image/jpeg',
            sizeBytes: 6 << 20,
          ),
          throwsA(
            isA<ApiFailure>().having(
              (f) => f.code,
              'code',
              'PAYLOAD_TOO_LARGE',
            ),
          ),
        );
      },
    );

    test('avatarUrl is read from /me and user summaries, and cached', () {
      final me = MeDto.fromJson(
        meJson(avatarUrl: 'https://s/a.jpg'),
      ).toEntity();
      expect(me.avatarUrl, 'https://s/a.jpg');
      final cached = MeDto.fromJson(MeDto.fromEntity(me)).toEntity();
      expect(cached.avatarUrl, 'https://s/a.jpg');
      expect(MeDto.fromJson(meJson()).toEntity().avatarUrl, isNull);

      final u = SocialJson.user({
        'id': 'u1',
        'username': 'aiman',
        'displayName': 'Aiman',
        'avatarUrl': 'https://s/b.jpg',
      });
      expect(u.avatarUrl, 'https://s/b.jpg');
      final noPhoto = SocialJson.user({
        'id': 'u1',
        'username': 'aiman',
        'displayName': 'Aiman',
      });
      expect(noPhoto.avatarUrl, isNull);
      // A new link for the same person is the same person.
      expect(u, noPhoto);
    });
  });

  group('ChangeProfilePhoto', () {
    test('ticket, upload to storage, then save the key', () async {
      final account = FakeAccountRepository(testMe(needsConsent: false));
      final uploader = FakeUploader();
      final me = await ChangeProfilePhoto(account: account, uploader: uploader)(
        _photo,
      );
      expect(account.avatarCalls, ['ticket', 'set:avatars/user-1/a1.jpg']);
      expect(uploader.uploads, ['avatars/user-1/a1.jpg']);
      expect(me.avatarUrl, 'https://storage.test/avatars/user-1/a1.jpg');
    });

    test(
      'a storage refusal is PHOTO_UPLOAD_FAILED and nothing is saved',
      () async {
        final account = FakeAccountRepository(testMe(needsConsent: false));
        final uploader = FakeUploader()
          ..fail['upload'] = const ApiFailure('NoSuchBucket', statusCode: 404);
        await expectLater(
          ChangeProfilePhoto(account: account, uploader: uploader)(_photo),
          throwsA(
            isA<NetworkFailure>().having(
              (f) => f.code,
              'code',
              SharePayment.photoUploadFailed,
            ),
          ),
        );
        expect(account.avatarCalls, ['ticket']);
      },
    );
  });

  group('square avatar rules', () {
    test('the centre square of a photo, never scaled up, at most 512', () {
      expect(ShareRules.centreSquare(1600, 1200), (
        left: 200,
        top: 0,
        side: 1200,
      ));
      expect(ShareRules.centreSquare(900, 1600), (
        left: 0,
        top: 350,
        side: 900,
      ));
      expect(ShareRules.centreSquare(300, 300), (left: 0, top: 0, side: 300));
      expect(ShareRules.avatarSide(1200), ShareRules.avatarEdge);
      expect(ShareRules.avatarSide(300), 300);
      expect(ShareRules.avatarSide(0), 1);
      expect(ShareRules.avatarEdge, lessThanOrEqualTo(ShareRules.photoMaxEdge));
    });

    testWidgets('cropSquare keeps the centre and shrinks to 512', (
      tester,
    ) async {
      await tester.runAsync(() async {
        final wide = await CompressPhotoProcessor.cropSquare(
          await _png(1600, 800),
        );
        expect(wide.side, 512);
        final small = await CompressPhotoProcessor.cropSquare(
          await _png(300, 200),
        );
        expect(small.side, 200);
        final codec = await ui.instantiateImageCodec(wide.png);
        final image = (await codec.getNextFrame()).image;
        expect((image.width, image.height), (512, 512));
        // The centre of a half red, half blue photo: red on the left edge,
        // blue on the right.
        final px = (await image.toByteData())!;
        int red(int x) => px.getUint8((256 * 512 + x) * 4);
        int blue(int x) => px.getUint8((256 * 512 + x) * 4 + 2);
        expect(red(5), greaterThan(200));
        expect(blue(506), greaterThan(200));
      });
    });
  });

  group('UserAvatar', () {
    appTest('initials without a photo; initials stay when it fails', (
      tester,
      app,
    ) async {
      await app.pump(
        tester,
        const Scaffold(
          body: Column(
            children: [
              UserAvatar(name: 'Mei Ling'),
              UserAvatar(
                name: 'Aiman Hakim',
                photoUrl: 'https://storage.test/avatars/a.jpg',
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('ML'), findsOneWidget);
      // The test HTTP client answers 400: the photo fails, the initials stay.
      expect(find.text('AH'), findsOneWidget);
      expect(find.byType(Image), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
