import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/error/failure.dart';
import 'package:bolui/core/network/api_client.dart';
import 'package:bolui/features/friends/data/datasources/remote/friends_remote.dart';
import 'package:bolui/features/friends/data/repositories/friends_repository_impl.dart';
import 'package:bolui/features/friends/domain/entities/friends.dart';
import 'package:bolui/features/groups/data/datasources/remote/groups_remote.dart';
import 'package:bolui/features/groups/data/repositories/groups_repository_impl.dart';
import 'package:bolui/features/leaderboard/data/datasources/remote/leaderboard_remote.dart';
import 'package:bolui/features/posts/data/datasources/local/post_links_store.dart';
import 'package:bolui/features/posts/data/datasources/remote/photo_upload_remote.dart';
import 'package:bolui/features/posts/data/datasources/remote/posts_remote.dart';
import 'package:bolui/features/posts/data/models/posts_dto.dart';
import 'package:bolui/features/posts/data/repositories/posts_repository_impl.dart';
import 'package:bolui/features/posts/domain/entities/post.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import '../../support/api_spy.dart';
import '../../support/social_fixtures.dart';

Map<String, Object?> requestJson(
  String id, {
  String direction = 'out',
  String status = 'pending',
}) => {
  'id': id,
  'direction': direction,
  'user': userJson('arif', name: 'Arif'),
  'status': status,
  'createdAt': '2026-11-20T00:00:00.000Z',
  'expiresAt': '2026-12-20T00:00:00.000Z',
};

Map<String, Object?> groupJson(String id, {bool owner = false}) => {
  'id': id,
  'name': 'Housemates PJ',
  'code': 'GRP-7M2N',
  'ownerId': 'owner',
  'isOwner': owner,
  'memberCount': 2,
  'joinedAt': '2026-07-05T05:53:00.000Z',
  'maxMembers': 10,
  'codeCreatedAt': '2026-07-05T05:53:00.000Z',
  'members': [
    {
      'user': userJson('owner'),
      'joinedAt': '2026-07-01T00:00:00Z',
      'isOwner': true,
    },
    {
      'user': userJson('me'),
      'joinedAt': '2026-07-05T00:00:00Z',
      'isOwner': false,
    },
  ],
  'pendingRequestCount': owner ? 1 : null,
  'createdAt': '2026-07-01T00:00:00Z',
};

Map<String, Object?> joinJson(String id) => {
  'id': id,
  'groupId': 'g1',
  'groupName': 'Housemates PJ',
  'user': userJson('kev.new'),
  'status': 'pending',
  'createdAt': '2026-11-20T00:00:00.000Z',
  'expiresAt': '2026-11-27T00:00:00.000Z',
};

Future<Failure> failureOf(Future<Object?> f) async {
  try {
    await f;
  } on Failure catch (e) {
    return e;
  }
  fail('no failure');
}

void main() {
  group('friends remote (BR-FRD-01..04)', () {
    late ApiSpy spy;
    late FriendsRepositoryImpl repo;
    setUp(() {
      spy = ApiSpy();
      repo = FriendsRepositoryImpl(FriendsRemote(spy.dio()));
    });

    test('TC-FRD-01 request by username: POST {username}', () async {
      spy.respond = (_) => ApiAnswer(201, requestJson('r1'));
      final r = await repo.sendToUsername(' arif ');
      expect(spy.last.method, 'POST');
      expect(spy.last.path, '/v1/friend-requests');
      expect(spy.last.json, {'username': 'arif'});
      expect(r.status, FriendRequestStatus.pending);
      expect(r.direction, RequestDirection.outgoing);
      expect(r.user.displayName, 'Arif');
    });

    test(
      'TC-FRD-02 a scanned code: POST {friendCode}; both asked = friends',
      () async {
        spy.respond = (_) => ApiAnswer(
          201,
          requestJson('r1', direction: 'in', status: 'accepted'),
        );
        final r = await repo.sendToCode('K7Q2MZ9D');
        expect(spy.last.json, {'friendCode': 'K7Q2MZ9D'});
        expect(r.isFriendship, isTrue);
      },
    );

    test('TR-API-04 error codes are mapped by code, never message', () async {
      for (final (status, code) in [
        (409, 'REQUEST_EXISTS'),
        (409, 'ALREADY_FRIENDS'),
        (409, 'FRIEND_LIMIT_REACHED'),
        (403, 'BLOCKED'),
        (404, 'NOT_FOUND'),
      ]) {
        spy.respond = (_) => ApiAnswer.error(
          status,
          code,
          details: code == 'FRIEND_LIMIT_REACHED' ? {'who': 'them'} : null,
        );
        final f = await failureOf(repo.sendToUsername('x')) as ApiFailure;
        expect((f.statusCode, f.code), (status, code));
        if (code == 'FRIEND_LIMIT_REACHED') expect(f.details['who'], 'them');
      }
    });

    test('lists read every page with limit and cursor', () async {
      spy.respond = (c) => ApiAnswer.ok({
        'items': [
          {
            'user': userJson(c.query['cursor'] ?? 'a'),
            'since': '2026-01-01T00:00:00Z',
          },
        ],
        'nextCursor': c.query['cursor'] == null ? 'b' : null,
      });
      final f = await repo.friends();
      expect(f.map((x) => x.user.id), ['a', 'b']);
      expect(spy.calls.map((c) => c.query), [
        {'limit': '50'},
        {'limit': '50', 'cursor': 'b'},
      ]);
    });

    test('requests in/out, accept, decline, cancel, remove, blocks', () async {
      spy.respond = (c) => switch (c.path) {
        '/v1/friend-requests' => ApiAnswer.ok({
          'items': [requestJson('r1', direction: 'in')],
          'nextCursor': null,
        }),
        '/v1/blocks' when c.method == 'GET' => ApiAnswer.ok({
          'items': [
            {'user': userJson('x'), 'blockedAt': '2026-11-01T00:00:00Z'},
          ],
          'nextCursor': null,
        }),
        final p when p.endsWith('/accept') || p.endsWith('/decline') =>
          ApiAnswer.ok(requestJson('r1', status: 'accepted')),
        _ => const ApiAnswer(204),
      };
      await repo.requests(RequestDirection.incoming);
      expect(spy.last.query['direction'], 'in');
      await repo.accept('r1');
      expect(spy.last.path, '/v1/friend-requests/r1/accept');
      await repo.decline('r1');
      expect(spy.last.path, '/v1/friend-requests/r1/decline');
      await repo.cancel('r1');
      expect(
        '${spy.last.method} ${spy.last.path}',
        'DELETE /v1/friend-requests/r1',
      );
      await repo.removeFriend('u1');
      expect('${spy.last.method} ${spy.last.path}', 'DELETE /v1/friends/u1');
      await repo.block('u1');
      expect(spy.last.path, '/v1/blocks');
      expect(spy.last.json, {'userId': 'u1'});
      await repo.unblock('u1');
      expect('${spy.last.method} ${spy.last.path}', 'DELETE /v1/blocks/u1');
      expect((await repo.blocks()).single.user.id, 'x');
    });

    test('exact username search; empty items = nobody', () async {
      spy.respond = (_) =>
          const ApiAnswer.ok({'items': [], 'nextCursor': null});
      expect(await repo.findByUsername('Nobody'), isNull);
      expect(spy.last.query, {'username': 'Nobody'});
      expect(await repo.findByUsername('  '), isNull);
      expect(spy.calls, hasLength(1));
    });

    test('my friend code', () async {
      spy.respond = (_) => const ApiAnswer.ok({
        'friendCode': 'NQNJJZ6S',
        'link': 'bolui://friend/NQNJJZ6S',
      });
      final c = await repo.myFriendCode();
      expect((c.code, c.link), ('NQNJJZ6S', 'bolui://friend/NQNJJZ6S'));
      expect(spy.last.path, '/v1/me/friend-code');
    });
  });

  group('groups remote (BR-GRP-01..05)', () {
    late ApiSpy spy;
    late GroupsRepositoryImpl repo;
    setUp(() {
      spy = ApiSpy();
      repo = GroupsRepositoryImpl(GroupsRemote(spy.dio()));
    });

    test('TC-GRP-01 create {name}; the group and its code', () async {
      spy.respond = (_) => ApiAnswer(201, groupJson('g1', owner: true));
      final g = await repo.create('  Housemates PJ ');
      expect(spy.last.path, '/v1/groups');
      expect(spy.last.json, {'name': 'Housemates PJ'});
      expect(g.isOwner, isTrue);
      expect(g.members, hasLength(2));
      expect(g.pendingRequestCount, 1);
      expect(g.code, matches(RegExp(r'^GRP-[A-HJ-NP-Z2-9]{4}$')));
    });

    test('join with a normalised code; ALREADY_MEMBER / NOT_FOUND', () async {
      spy.respond = (_) => ApiAnswer(201, joinJson('j1'));
      await repo.requestToJoin('grp7m2n');
      expect(spy.last.json, {'code': 'GRP-7M2N'});
      spy.respond = (_) => ApiAnswer.error(409, 'ALREADY_MEMBER');
      expect(
        ((await failureOf(repo.requestToJoin('GRP-7M2N'))) as ApiFailure).code,
        'ALREADY_MEMBER',
      );
      spy.respond = (_) => ApiAnswer.error(404, 'NOT_FOUND');
      expect(
        ((await failureOf(repo.requestToJoin('GRP-7M2N'))) as ApiFailure).code,
        'NOT_FOUND',
      );
    });

    test('TC-GRP-03/04/05 approve maps GROUP_FULL, GROUP_LIMIT_REACHED, '
        'REQUEST_EXPIRED', () async {
      for (final (status, code) in [
        (409, 'GROUP_FULL'),
        (409, 'GROUP_LIMIT_REACHED'),
        (410, 'REQUEST_EXPIRED'),
      ]) {
        spy.respond = (_) => ApiAnswer.error(status, code);
        final f = await failureOf(repo.approve('j1')) as ApiFailure;
        expect(f.code, code);
        expect(spy.last.path, '/v1/join-requests/j1/approve');
      }
    });

    test('owner routes and leave/remove paths', () async {
      spy.respond = (c) => switch (c.path) {
        '/v1/groups/g1/join-requests' => ApiAnswer.ok({
          'items': [joinJson('j1')],
          'nextCursor': null,
        }),
        '/v1/join-requests/j1/decline' => ApiAnswer.ok(joinJson('j1')),
        '/v1/groups/g1/members/me' => const ApiAnswer(204),
        _ => ApiAnswer.ok(groupJson('g1', owner: true)),
      };
      await repo.rename('g1', 'New name');
      expect(spy.last.method, 'PATCH');
      expect(spy.last.json, {'name': 'New name'});
      await repo.newCode('g1');
      expect('${spy.last.method} ${spy.last.path}', 'POST /v1/groups/g1/code');
      expect((await repo.joinRequests('g1')).single.user.username, 'kev.new');
      await repo.decline('j1');
      await repo.removeMember('g1', 'me');
      expect(
        '${spy.last.method} ${spy.last.path}',
        'DELETE /v1/groups/g1/members/me',
      );
    });

    test('TC-GRP-09 removed notices', () async {
      spy.respond = (_) => const ApiAnswer.ok({
        'items': [
          {
            'id': 'n1',
            'kind': 'removed_from_group',
            'groupName': 'Office Lunch',
            'message': 'You were removed from Office Lunch',
            'createdAt': '2026-11-30T00:00:00Z',
          },
          {
            'id': 'n2',
            'kind': 'something_new',
            'groupName': 'x',
            'message': 'y',
          },
        ],
      });
      final n = await repo.takeNotices();
      expect(spy.last.path, '/v1/me/notices');
      expect(n.map((x) => x.groupName), ['Office Lunch']);
    });
  });

  test('leaderboard: month and tab query; entries parsed', () async {
    final spy = ApiSpy(
      (_) => ApiAnswer.ok({
        'groupId': 'g1',
        'groupName': 'Office Lunch',
        'month': '2026-10',
        'isCurrentMonth': false,
        'tab': 'food',
        'tabs': [
          {'id': 'total', 'name': 'Total', 'colorHex': null},
          {'id': 'food', 'name': 'Food', 'colorHex': '#E5483B'},
        ],
        'entries': [
          {
            'user': userJson('farah.saves'),
            'rank': 1,
            'ranked': true,
            'total': '100.00',
            'isMe': true,
          },
          {
            'user': userJson('kev'),
            'rank': null,
            'ranked': false,
            'total': '0.00',
            'isMe': false,
          },
        ],
      }),
    );
    final b = await LeaderboardRemote(
      spy.dio(),
    ).get('g1', month: '2026-10', tab: 'food');
    expect(spy.last.path, '/v1/groups/g1/leaderboard');
    expect(spy.last.query, {'month': '2026-10', 'tab': 'food'});
    expect(b.entries.first.total.toString(), '100');
    expect(b.entries.first.isMe, isTrue);
    expect(b.entries.last.rank, isNull);
    expect(b.tabs.last.colorHex, '#E5483B');
  });

  group('posts remote (BR-PST, BR-REA)', () {
    late ApiSpy spy;
    late PostsRepositoryImpl repo;
    setUp(() {
      spy = ApiSpy();
      repo = PostsRepositoryImpl(PostsRemote(spy.dio()));
    });

    test(
      'TC-PST-01 POST /v1/posts body is CreatePostDto; marked idempotent',
      () async {
        spy.respond = (_) => ApiAnswer(201, postJson('p1', isMine: true));
        await repo.create(
          id: '0193f6b2-0000-7000-8000-000000000001',
          paymentId: 'pay-1',
          caption: 'Kopi',
          photoKey: 'posts/u/1.jpg',
          audience: const PostAudience(friends: true, groupIds: ['g1']),
        );
        expect(spy.last.json, {
          'id': '0193f6b2-0000-7000-8000-000000000001',
          'paymentId': 'pay-1',
          'caption': 'Kopi',
          'photoKey': 'posts/u/1.jpg',
          'audience': {
            'friends': true,
            'groupIds': ['g1'],
          },
        });
        expect(spy.last.options.extra[ApiExtra.idempotent], isTrue);
      },
    );

    test('no caption and no photo are left out', () async {
      spy.respond = (_) => ApiAnswer(201, postJson('p1'));
      await repo.create(
        id: 'p1',
        paymentId: 'pay-1',
        audience: const PostAudience(friends: false, groupIds: ['g1']),
      );
      expect((spy.last.json! as Map).keys, ['id', 'paymentId', 'audience']);
    });

    test('PAYMENT_NOT_SYNCED and PAYLOAD_TOO_LARGE keep their codes', () async {
      spy.respond = (_) => ApiAnswer.error(409, 'PAYMENT_NOT_SYNCED');
      expect(
        ((await failureOf(
                  repo.create(
                    id: 'p',
                    paymentId: 'x',
                    audience: const PostAudience(friends: true),
                  ),
                ))
                as ApiFailure)
            .code,
        'PAYMENT_NOT_SYNCED',
      );
      spy.respond = (_) => ApiAnswer.error(413, 'PAYLOAD_TOO_LARGE');
      final f =
          await failureOf(
                repo.requestPhotoUpload(
                  contentType: 'image/jpeg',
                  sizeBytes: 6 << 20,
                ),
              )
              as ApiFailure;
      expect(f.code, 'PAYLOAD_TOO_LARGE');
      expect(spy.last.json, {
        'contentType': 'image/jpeg',
        'sizeBytes': 6 << 20,
      });
    });

    test('the feed: cursor paging and the PostDto fields', () async {
      spy.respond = (_) => ApiAnswer.ok({
        'items': [
          postJson(
            'p1',
            photoUrl: 'https://storage.test/post-photos/k.jpg?token=sig',
            reactions: {'wow': 2},
            myReaction: 'wow',
          ),
        ],
        'nextCursor': 'c2',
      });
      final page = await repo.feed(cursor: 'c1');
      expect(spy.last.query, {'limit': '20', 'cursor': 'c1'});
      final p = page.items.single;
      expect(page.nextCursor, 'c2');
      expect(p.amount.toString(), '12.5');
      expect(p.paidOn, '2026-11-29');
      expect(p.reactions.counts.of(ReactionKind.wow), 2);
      expect(p.reactions.mine, ReactionKind.wow);
      expect(p.photoUrl, 'https://storage.test/post-photos/k.jpg?token=sig');
      expect(p.paymentId, isNull);
    });

    test(
      'my posts: GET /v1/me/posts with the cursor; audience and photos',
      () async {
        spy.respond = (_) => ApiAnswer.ok({
          'items': [
            {
              ...postJson('p1', isMine: true, paymentId: 'pay-1'),
              'author': userJson(
                'me',
                name: 'Mei',
                avatarUrl: 'https://storage.test/avatars/me/a.jpg?sig',
              ),
            },
          ],
          'nextCursor': null,
        });
        final page = await repo.myPosts(
          MyPostsState.archived,
          cursor: 'c1',
          limit: 10,
        );
        expect('${spy.last.method} ${spy.last.path}', 'GET /v1/me/posts');
        expect(spy.last.query, {
          'state': 'archived',
          'limit': '10',
          'cursor': 'c1',
        });
        final p = page.items.single;
        expect(page.nextCursor, isNull);
        expect(p.isMine, isTrue);
        expect(p.audience?.friends, isTrue);
        expect(p.audience?.groupIds, ['g1']);
        expect(p.author.avatarUrl, 'https://storage.test/avatars/me/a.jpg?sig');
        expect(p.visibleUntil, DateTime.utc(2026, 11, 30, 9, 57, 20));
        await repo.myPosts(MyPostsState.live);
        expect(spy.last.query, {'state': 'live', 'limit': '20'});
        // Everywhere else a user without a photo has none.
        spy.respond = (_) => ApiAnswer.ok({
          'items': [postJson('p2')],
          'nextCursor': null,
        });
        expect((await repo.feed()).items.single.author.avatarUrl, isNull);
      },
    );

    test(
      'TC-REA-01 PUT {kind} and DELETE reaction; TC-REA-02 FORBIDDEN',
      () async {
        spy.respond = (c) => c.path.endsWith('/reactions')
            ? ApiAnswer.error(403, 'FORBIDDEN')
            : const ApiAnswer.ok({
                'postId': 'p1',
                'reactions': {
                  'like': 1,
                  'wow': 0,
                  'same': 0,
                  'ouch': 0,
                  'smart': 0,
                },
                'myReaction': 'like',
              });
        final s = await repo.react('p1', ReactionKind.like);
        expect(
          '${spy.last.method} ${spy.last.path}',
          'PUT /v1/posts/p1/reaction',
        );
        expect(spy.last.json, {'kind': 'like'});
        expect(s.mine, ReactionKind.like);
        await repo.removeReaction('p1');
        expect(
          '${spy.last.method} ${spy.last.path}',
          'DELETE /v1/posts/p1/reaction',
        );
        final f = await failureOf(repo.reactors('p1')) as ApiFailure;
        expect(f.code, 'FORBIDDEN');
      },
    );

    test('a network error is a NetworkFailure', () async {
      final dio = Dio(BaseOptions(baseUrl: 'http://api.test'))
        ..httpClientAdapter = _Offline();
      final f = await failureOf(PostsRemote(dio).get('p1'));
      expect(f, isA<NetworkFailure>());
    });
  });

  test('TR-MED-01 the photo upload: PUT of the bytes to the URL with exactly '
      'the given headers; no BoLui headers', () async {
    final spy = ApiSpy((_) => const ApiAnswer(200, ''));
    final uploader = PresignedPhotoUploader(
      PresignedPhotoUploader.buildDio(adapter: spy),
    );
    const url = 'https://storage.test/upload/sign/post-photos/u/1.jpg?token=t';
    final ticket = PostsDto.ticket({
      'key': 'posts/u/1.jpg',
      'url': url,
      'method': 'PUT',
      'headers': {'Content-Type': 'image/jpeg'},
      'expiresAt': '2026-11-30T05:00:00Z',
    });
    expect(ticket.key, 'posts/u/1.jpg');
    expect(ticket.headers, {'Content-Type': 'image/jpeg'});
    await uploader.upload(
      ticket,
      const PreparedPhoto(
        bytes: [0xFF, 0xD8, 0xFF],
        contentType: 'image/jpeg',
        width: 10,
        height: 10,
      ),
    );
    final c = spy.last;
    expect(c.method, 'PUT');
    expect(c.options.uri.toString(), url);
    expect(c.bytes, [0xFF, 0xD8, 0xFF]);
    expect(c.options.contentType, 'image/jpeg');
    expect(c.headers.keys.map((k) => k.toLowerCase()).toSet(), {
      'content-type',
      'content-length',
    });
    expect(c.options.sendTimeout, ApiTimeouts.upload);
  });

  test('BR-PST-05 post links in shared_preferences', () async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final links = PrefsPostLinks(SharedPreferencesAsync());
    await links.add('pay-1', 'p1');
    await links.add('pay-1', 'p1');
    await links.add('pay-1', 'p2');
    await links.add('pay-2', 'p3');
    expect(await links.postIdsOf('pay-1'), ['p1', 'p2']);
    await links.removePost('p1');
    expect(await links.postIdsOf('pay-1'), ['p2']);
    await links.removePayment('pay-1');
    expect(await links.postIdsOf('pay-1'), isEmpty);
    expect(await links.postIdsOf('pay-2'), ['p3']);
    await links.clear();
    expect(await links.postIdsOf('pay-2'), isEmpty);
  });
}

class _Offline implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) => throw DioException.connectionError(
    requestOptions: options,
    reason: 'offline',
  );

  @override
  void close({bool force = false}) {}
}
