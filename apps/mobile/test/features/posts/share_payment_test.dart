import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/error/failure.dart';
import 'package:bolui/features/posts/domain/entities/post.dart';
import 'package:bolui/features/posts/domain/usecases/share_payment.dart';

import '../../support/fake_social.dart';

const photo = PreparedPhoto(
  bytes: [1, 2, 3],
  contentType: 'image/jpeg',
  width: 1600,
  height: 1200,
);

ShareRequest req({
  bool ownTransfer = false,
  PostAudience audience = const PostAudience(friends: true),
  String caption = ' Kopi time ',
  PreparedPhoto? photo,
  String? uploadedPhotoKey,
}) => ShareRequest(
  postId: 'post-1',
  paymentId: 'pay-1',
  ownTransfer: ownTransfer,
  audience: audience,
  caption: caption,
  photo: photo,
  uploadedPhotoKey: uploadedPhotoKey,
);

void main() {
  late SocialFakes f;
  late SharePayment share;

  setUp(() {
    f = SocialFakes();
    share = SharePayment(
      posts: f.posts,
      uploader: f.uploader,
      pusher: f.pusher,
      links: f.links,
    );
  });

  test('TC-PST-01 a synced payment posts once with the client id', () async {
    final p = await share(req());
    expect(p.id, 'post-1');
    expect(f.pusher.pushes, 0);
    expect(f.posts.created.single, {
      'id': 'post-1',
      'paymentId': 'pay-1',
      'caption': 'Kopi time',
      'photoKey': null,
      'friends': true,
      'groupIds': <String>[],
    });
    expect(await f.links.postIdsOf('pay-1'), ['post-1']);
  });

  test('TC-PST-02 a payment not synced yet is pushed first', () async {
    f.pusher.synced = false;
    await share(req());
    expect(f.pusher.pushes, 1);
    expect(f.posts.created, hasLength(1));
  });

  test('TC-PST-02 PAYMENT_NOT_SYNCED: push, then retry once', () async {
    final once = _FailOnce(f.posts);
    share = SharePayment(
      posts: once,
      uploader: f.uploader,
      pusher: f.pusher,
      links: f.links,
    );
    final p = await share(req());
    expect(p.id, 'post-1');
    expect(once.failures, 1);
    expect(f.pusher.pushes, 1);
    expect(f.posts.created, hasLength(1));
    expect(f.posts.created.single['id'], 'post-1');
  });

  test('a second PAYMENT_NOT_SYNCED is reported, no endless loop', () async {
    f.posts.fail['create'] = const ApiFailure(
      'PAYMENT_NOT_SYNCED',
      statusCode: 409,
    );
    await expectLater(
      share(req()),
      throwsA(
        isA<ApiFailure>().having((e) => e.code, 'code', 'PAYMENT_NOT_SYNCED'),
      ),
    );
    expect(f.posts.calls.where((c) => c == 'create'), hasLength(2));
    expect(f.pusher.pushes, 1);
  });

  test(
    'TR-MED-01 the photo is uploaded, then the post holds its key',
    () async {
      String? reported;
      await share(req(photo: photo), onPhotoUploaded: (k) => reported = k);
      expect(f.posts.calls, ['ticket', 'create']);
      expect(f.uploader.uploads, ['posts/me/photo-1.jpg']);
      expect(reported, 'posts/me/photo-1.jpg');
      expect(f.posts.created.single['photoKey'], 'posts/me/photo-1.jpg');
    },
  );

  test('a photo the storage refuses is a photo upload failure, not a '
      'missing post, and nothing is posted', () async {
    f.uploader.fail['upload'] = const ApiFailure('NOT_FOUND', statusCode: 404);
    await expectLater(
      share(req(photo: photo)),
      throwsA(
        isA<NetworkFailure>()
            .having((e) => e.code, 'code', SharePayment.photoUploadFailed)
            .having((e) => e.statusCode, 'statusCode', 404),
      ),
    );
    expect(f.posts.created, isEmpty);
  });

  test('a retry of the same draft does not upload the photo again', () async {
    await share(req(photo: photo, uploadedPhotoKey: 'posts/me/old.jpg'));
    expect(f.uploader.uploads, isEmpty);
    expect(f.posts.created.single['photoKey'], 'posts/me/old.jpg');
  });

  test('BR-PST-04 no audience and TC-PST-03 own transfer are refused '
      'before any call', () async {
    await expectLater(
      share(req(audience: const PostAudience(friends: false))),
      throwsA(isA<ValidationFailure>()),
    );
    await expectLater(
      share(req(ownTransfer: true)),
      throwsA(isA<ValidationFailure>()),
    );
    expect(f.posts.calls, isEmpty);
  });
}

/// Answers PAYMENT_NOT_SYNCED to the first create only.
class _FailOnce extends FakePostsRepository {
  _FailOnce(this.inner);

  final FakePostsRepository inner;
  int failures = 0;

  @override
  Future<Post> create({
    required String id,
    required String paymentId,
    String? caption,
    String? photoKey,
    required PostAudience audience,
  }) async {
    if (failures == 0) {
      failures++;
      throw const ApiFailure('PAYMENT_NOT_SYNCED', statusCode: 409);
    }
    return inner.create(
      id: id,
      paymentId: paymentId,
      caption: caption,
      photoKey: photoKey,
      audience: audience,
    );
  }
}
