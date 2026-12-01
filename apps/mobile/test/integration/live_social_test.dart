import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/network/api_client.dart';
import 'package:bolui/core/utils/clock.dart';
import 'package:bolui/core/utils/ids.dart';
import 'package:bolui/features/groups/data/datasources/remote/groups_remote.dart';
import 'package:bolui/features/groups/data/repositories/groups_repository_impl.dart';
import 'package:bolui/features/leaderboard/data/datasources/remote/leaderboard_remote.dart';
import 'package:bolui/features/posts/data/datasources/remote/photo_upload_remote.dart';
import 'package:bolui/features/posts/data/datasources/remote/posts_remote.dart';
import 'package:bolui/features/posts/data/repositories/posts_repository_impl.dart';
import 'package:bolui/features/posts/domain/entities/post.dart';
import 'package:bolui/features/posts/domain/usecases/share_payment.dart';

import '../support/fake_social.dart';

class _Dev implements ApiCredentials {
  _Dev(this.devUser);

  @override
  final String? devUser;

  @override
  Future<String?> bearerToken({bool forceRefresh = false}) async => null;

  @override
  Future<void> onUnauthorized() async {}
}

/// The pre-signed URLs are signed for the emulator host (10.0.2.2); from the
/// test machine the same LocalStack is on localhost.
class _ToLocalhost implements HttpClientAdapter {
  final _inner = HttpClientAdapter();

  @override
  Future<ResponseBody> fetch(
    RequestOptions o,
    Stream<Uint8List>? body,
    Future<void>? cancel,
  ) {
    o.path = o.uri.toString().replaceFirst('10.0.2.2', 'localhost');
    return _inner.fetch(o, body, cancel);
  }

  @override
  void close({bool force = false}) => _inner.close(force: force);
}

/// E2E-07 against the real local stack (API + LocalStack, seeded):
/// `BOLUI_API_URL=http://localhost:3000 BOLUI_PHOTO=/path/to.jpg
///  fvm flutter test test/integration/live_social_test.dart`.
void main() {
  final base = Platform.environment['BOLUI_API_URL'];
  final photoPath = Platform.environment['BOLUI_PHOTO'];
  final skip = base == null || photoPath == null
      ? 'BOLUI_API_URL / BOLUI_PHOTO not set'
      : null;

  Dio dio(String user) => buildApiDio(
    baseUrl: base!,
    envName: 'dev',
    clock: const SystemClock(),
    versionCode: () async => '1',
    credentials: () => _Dev(user),
    onUpgradeRequired: () {},
    onClockSkew: (_) {},
  );

  test('E2E-07 danieltan shares a payment with a photo to Housemates PJ and '
      'Friends; meiling sees it once and reacts', () async {
    final daniel = PostsRepositoryImpl(PostsRemote(dio('danieltan')));
    final mei = PostsRepositoryImpl(PostsRemote(dio('meiling')));

    // The feed loads, with photo links.
    final feed = await daniel.feed();
    expect(feed.items, isNotEmpty);
    final own = feed.items.firstWhere((p) => p.isMine && p.paymentId != null);
    final withPhoto = feed.items.where((p) => p.photoUrl != null).toList();
    expect(withPhoto, isNotEmpty);
    final img = await (Dio()..httpClientAdapter = _ToLocalhost()).get<List<int>>(
      withPhoto.first.photoUrl!,
      options: Options(responseType: ResponseType.bytes),
    );
    expect(img.statusCode, 200);
    expect(img.data, isNotEmpty);

    // A group leaderboard loads.
    final groups = GroupsRepositoryImpl(GroupsRemote(dio('danieltan')));
    final housemates = (await groups.myGroups()).firstWhere(
      (g) => g.name == 'Housemates PJ',
    );
    final board = await LeaderboardRemote(dio('danieltan')).get(housemates.id);
    expect(board.tabs.first.id, 'total');
    expect(board.entries.where((e) => e.isMe), hasLength(1));

    // Share with a photo.
    final bytes = await File(photoPath!).readAsBytes();
    final share = SharePayment(
      posts: daniel,
      uploader: PresignedPhotoUploader(
        PresignedPhotoUploader.buildDio(adapter: _ToLocalhost()),
      ),
      pusher: FakePusher(),
      links: MemoryPostLinks(),
    );
    final postId = const UuidV7Generator().newId();
    final post = await share(
      ShareRequest(
        postId: postId,
        paymentId: own.paymentId!,
        ownTransfer: false,
        audience: PostAudience(friends: true, groupIds: [housemates.id]),
        caption: 'E2E-07 live check',
        photo: PreparedPhoto(
          bytes: bytes,
          contentType: 'image/jpeg',
          width: 360,
          height: 800,
        ),
      ),
    );
    addTearDown(() => daniel.delete(post.id));
    expect(post.id, postId);
    expect(post.photoUrl, isNotNull);

    // Meiling sees it once (friends and group), and reacts.
    final meiFeed = await mei.feed(limit: 50);
    expect(meiFeed.items.where((p) => p.id == postId), hasLength(1));
    final r = await mei.react(postId, ReactionKind.wow);
    expect(r.mine, ReactionKind.wow);
    expect(r.counts.of(ReactionKind.wow), 1);

    // The author sees who reacted; meiling may not (TC-REA-02).
    final who = await daniel.reactors(postId);
    expect(who.single.user.username, 'meiling');
    await expectLater(mei.reactors(postId), throwsA(isA<Object>()));
  }, skip: skip);
}
