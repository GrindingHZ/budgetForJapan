import 'dart:async';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:bolui/core/di/session.dart';
import 'package:bolui/core/di/social.dart';
import 'package:bolui/core/error/failure.dart';
import 'package:bolui/features/friends/domain/entities/friends.dart';
import 'package:bolui/features/friends/domain/entities/user_summary.dart';
import 'package:bolui/features/friends/domain/repositories/friends_repository.dart';
import 'package:bolui/features/groups/domain/entities/group.dart';
import 'package:bolui/features/groups/domain/repositories/groups_repository.dart';
import 'package:bolui/features/leaderboard/domain/entities/leaderboard.dart';
import 'package:bolui/features/leaderboard/domain/repositories/leaderboard_repository.dart';
import 'package:bolui/features/posts/domain/entities/post.dart';
import 'package:bolui/features/posts/domain/repositories/posts_repository.dart';

import 'social_fixtures.dart';
import 'social_fixtures.dart' as fx;

/// In-memory social repositories for widget and view-model tests. A test
/// sets [fail] (by method name) to make one call throw.
mixin _Failing {
  final calls = <String>[];
  final fail = <String, Failure>{};

  /// A call that waits until its completer completes.
  final gates = <String, Completer<void>>{};

  Future<T> run<T>(String name, T Function() body) async {
    calls.add(name);
    final gate = gates[name];
    if (gate != null) await gate.future;
    final f = fail[name];
    if (f != null) throw f;
    return body();
  }
}

FriendRequest request(
  String id,
  UserSummary u, {
  RequestDirection d = RequestDirection.incoming,
  FriendRequestStatus status = FriendRequestStatus.pending,
}) => FriendRequest(
  id: id,
  direction: d,
  user: u,
  status: status,
  createdAt: DateTime.utc(2026, 11, 20),
  expiresAt: DateTime.utc(2026, 12, 20),
);

class FakeFriendsRepository with _Failing implements FriendsRepository {
  final friendsList = <Friend>[];
  final incoming = <FriendRequest>[];
  final outgoing = <FriendRequest>[];
  final blocked = <BlockedUser>[];
  final users = <String, UserSummary>{};
  FriendRequestStatus sendStatus = FriendRequestStatus.pending;
  String? sentCode;
  String? sentUsername;

  @override
  Future<List<Friend>> friends() => run('friends', () => [...friendsList]);

  @override
  Future<List<FriendRequest>> requests(RequestDirection direction) => run(
    'requests',
    () =>
        direction == RequestDirection.incoming ? [...incoming] : [...outgoing],
  );

  @override
  Future<UserSummary?> findByUsername(String username) =>
      run('find', () => users[username.toLowerCase()]);

  @override
  Future<FriendRequest> sendToUsername(String username) =>
      run('sendToUsername', () {
        sentUsername = username;
        return request(
          'r-new',
          users[username] ?? user(username),
          d: RequestDirection.outgoing,
          status: sendStatus,
        );
      });

  @override
  Future<FriendRequest> sendToCode(String code) => run('sendToCode', () {
    sentCode = code;
    return request(
      'r-code',
      user('arif', name: 'Arif'),
      d: RequestDirection.outgoing,
      status: sendStatus,
    );
  });

  @override
  Future<FriendRequest> accept(String requestId) => run('accept', () {
    final r = incoming.firstWhere((r) => r.id == requestId);
    incoming.remove(r);
    friendsList.add(Friend(user: r.user, since: DateTime.utc(2026, 11, 30)));
    return request(r.id, r.user, status: FriendRequestStatus.accepted);
  });

  @override
  Future<FriendRequest> decline(String requestId) => run('decline', () {
    final r = incoming.firstWhere((r) => r.id == requestId);
    incoming.remove(r);
    return request(r.id, r.user, status: FriendRequestStatus.declined);
  });

  @override
  Future<void> cancel(String requestId) =>
      run('cancel', () => outgoing.removeWhere((r) => r.id == requestId));

  @override
  Future<void> removeFriend(String userId) => run(
    'removeFriend',
    () => friendsList.removeWhere((f) => f.user.id == userId),
  );

  @override
  Future<List<BlockedUser>> blocks() => run('blocks', () => [...blocked]);

  @override
  Future<void> block(String userId) => run('block', () {
    final f = friendsList.firstWhere((f) => f.user.id == userId);
    friendsList.remove(f);
    blocked.add(BlockedUser(user: f.user, blockedAt: DateTime.utc(2026)));
  });

  @override
  Future<void> unblock(String userId) =>
      run('unblock', () => blocked.removeWhere((b) => b.user.id == userId));

  @override
  Future<FriendCode> myFriendCode() => run(
    'myFriendCode',
    () => const FriendCode(code: 'K7Q2MZ9D', link: 'bolui://friend/K7Q2MZ9D'),
  );
}

GroupMember member(String id, {bool owner = false, String? name}) =>
    GroupMember(
      user: user(id, name: name),
      joinedAt: DateTime.utc(2026, 7, 1),
      isOwner: owner,
    );

GroupDetail groupDetail(
  String id, {
  String name = 'Housemates PJ',
  String code = 'GRP-7M2N',
  bool isOwner = false,
  String ownerId = 'owner',
  List<GroupMember>? members,
  DateTime? createdAt,
}) {
  final m =
      members ??
      [member(ownerId, owner: true, name: 'Owen'), member('me', name: 'Mei')];
  return GroupDetail(
    id: id,
    name: name,
    code: code,
    ownerId: ownerId,
    isOwner: isOwner,
    memberCount: m.length,
    maxMembers: 10,
    members: m,
    pendingRequestCount: isOwner ? 0 : null,
    codeCreatedAt: DateTime.utc(2026, 7, 1),
    createdAt: createdAt,
  );
}

GroupSummary summaryOf(GroupDetail g) => GroupSummary(
  id: g.id,
  name: g.name,
  code: g.code,
  ownerId: g.ownerId,
  isOwner: g.isOwner,
  memberCount: g.memberCount,
  joinedAt: DateTime.utc(2026, 7, 1),
);

class FakeGroupsRepository with _Failing implements GroupsRepository {
  final groups = <String, GroupDetail>{};
  final requests = <String, List<JoinRequest>>{};
  final notices = <RemovedNotice>[];
  String? joinedCode;
  final removed = <(String, String)>[];

  @override
  Future<List<GroupSummary>> myGroups() =>
      run('myGroups', () => groups.values.map(summaryOf).toList());

  @override
  Future<GroupDetail> create(String name) => run('create', () {
    final g = groupDetail(
      'g-new',
      name: name,
      isOwner: true,
      ownerId: 'me',
      members: [member('me', owner: true, name: 'Mei')],
    );
    groups[g.id] = g;
    return g;
  });

  @override
  Future<GroupDetail> group(String id) => run('group', () {
    final g = groups[id];
    if (g == null) throw const ApiFailure('NOT_FOUND', statusCode: 404);
    return g;
  });

  @override
  Future<GroupDetail> rename(String id, String name) => run('rename', () {
    final g = groups[id]!;
    return groups[id] = groupDetail(
      id,
      name: name,
      code: g.code,
      isOwner: g.isOwner,
      ownerId: g.ownerId,
      members: g.members,
    );
  });

  @override
  Future<GroupDetail> newCode(String id) => run('newCode', () {
    final g = groups[id]!;
    return groups[id] = groupDetail(
      id,
      name: g.name,
      code: 'GRP-9XYZ',
      isOwner: g.isOwner,
      ownerId: g.ownerId,
      members: g.members,
    );
  });

  @override
  Future<JoinRequest> requestToJoin(String code) => run('join', () {
    joinedCode = code;
    return JoinRequest(
      id: 'j1',
      groupId: 'g9',
      groupName: 'Office Lunch',
      user: user('me'),
      status: JoinRequestStatus.pending,
      createdAt: DateTime.utc(2026, 11, 30),
      expiresAt: DateTime.utc(2026, 12, 7),
    );
  });

  @override
  Future<List<JoinRequest>> joinRequests(String groupId) =>
      run('joinRequests', () => [...?requests[groupId]]);

  @override
  Future<JoinRequest> approve(String requestId) =>
      run('approve', () => _take(requestId, JoinRequestStatus.approved));

  @override
  Future<JoinRequest> decline(String requestId) =>
      run('decline', () => _take(requestId, JoinRequestStatus.declined));

  JoinRequest _take(String id, JoinRequestStatus s) {
    for (final list in requests.values) {
      final i = list.indexWhere((r) => r.id == id);
      if (i >= 0) {
        final r = list.removeAt(i);
        return JoinRequest(
          id: r.id,
          groupId: r.groupId,
          groupName: r.groupName,
          user: r.user,
          status: s,
          createdAt: r.createdAt,
          expiresAt: r.expiresAt,
        );
      }
    }
    throw const ApiFailure('NOT_FOUND', statusCode: 404);
  }

  @override
  Future<void> removeMember(String groupId, String userId) =>
      run('removeMember', () => removed.add((groupId, userId)));

  @override
  Future<List<RemovedNotice>> takeNotices() => run('notices', () {
    final out = [...notices];
    notices.clear();
    return out;
  });
}

class FakeLeaderboardRepository with _Failing implements LeaderboardRepository {
  Leaderboard Function(String groupId, String? month, String? tab)? answer;
  final queries = <(String, String?, String?)>[];

  @override
  Future<Leaderboard> leaderboard(
    String groupId, {
    String? month,
    String? tab,
  }) => run('leaderboard', () {
    queries.add((groupId, month, tab));
    return answer!(groupId, month, tab);
  });
}

class FakePostsRepository with _Failing implements PostsRepository {
  final feedPages = <String?, FeedPage>{};
  final posts = <String, Post>{};
  final created = <Map<String, Object?>>[];
  final deleted = <String>[];
  final reactorsOf = <String, List<Reactor>>{};
  ReactionState Function(String postId, ReactionKind? kind)? reactAnswer;
  int ticketCalls = 0;

  @override
  Future<Post> create({
    required String id,
    required String paymentId,
    String? caption,
    String? photoKey,
    required PostAudience audience,
  }) => run('create', () {
    created.add({
      'id': id,
      'paymentId': paymentId,
      'caption': caption,
      'photoKey': photoKey,
      'friends': audience.friends,
      'groupIds': audience.groupIds,
    });
    return fx.post(id, isMine: true, paymentId: paymentId);
  });

  /// A page whose answer waits until its completer completes.
  final feedGates = <String?, Completer<void>>{};

  @override
  Future<FeedPage> feed({String? cursor, int limit = 20}) async {
    final gate = feedGates[cursor];
    if (gate != null) await gate.future;
    return run('feed', () => feedPages[cursor] ?? const FeedPage([], null));
  }

  /// Live (under 24 hours) and archived pages by cursor (GET /v1/me/posts).
  final livePages = <String?, FeedPage>{};
  final archivePages = <String?, FeedPage>{};

  @override
  Future<FeedPage> myPosts(
    MyPostsState state, {
    String? cursor,
    int limit = 20,
  }) => run(
    state == MyPostsState.live ? 'livePosts' : 'archivedPosts',
    () =>
        (state == MyPostsState.live ? livePages : archivePages)[cursor] ??
        const FeedPage([], null),
  );

  @override
  Future<Post> post(String id) => run('post', () {
    final p = posts[id];
    if (p == null) throw const ApiFailure('NOT_FOUND', statusCode: 404);
    return p;
  });

  @override
  Future<void> delete(String id) => run('delete', () => deleted.add(id));

  @override
  Future<ReactionState> react(String postId, ReactionKind kind) =>
      run('react', () => reactAnswer!(postId, kind));

  @override
  Future<ReactionState> removeReaction(String postId) =>
      run('removeReaction', () => reactAnswer!(postId, null));

  @override
  Future<List<Reactor>> reactors(String postId) =>
      run('reactors', () => [...?reactorsOf[postId]]);

  @override
  Future<PhotoUploadTicket> requestPhotoUpload({
    required String contentType,
    required int sizeBytes,
  }) => run('ticket', () {
    ticketCalls++;
    return PhotoUploadTicket(
      key: 'posts/me/photo-$ticketCalls.jpg',
      url: 'https://storage.test/upload/sign/post-photos/photo.jpg',
      headers: const {'Content-Type': 'image/jpeg'},
      expiresAt: DateTime.utc(2026, 11, 30, 5),
    );
  });
}

class FakeUploader with _Failing implements PhotoUploader {
  final uploads = <String>[];

  @override
  Future<void> upload(PhotoUploadTicket ticket, PreparedPhoto photo) =>
      run('upload', () => uploads.add(ticket.key));
}

class FakePusher implements PaymentPusher {
  FakePusher({this.synced = true});

  bool synced;
  int pushes = 0;

  @override
  Future<bool> isSynced(String paymentId) async => synced;

  @override
  Future<bool> pushNow() async {
    pushes++;
    synced = true;
    return true;
  }
}

class MemoryPostLinks implements PostLinksRepository {
  final map = <String, List<String>>{};

  @override
  Future<void> add(String paymentId, String postId) async {
    final l = map.putIfAbsent(paymentId, () => []);
    if (!l.contains(postId)) l.add(postId);
  }

  @override
  Future<List<String>> postIdsOf(String paymentId) async => [
    ...?map[paymentId],
  ];

  @override
  Future<void> removePayment(String paymentId) async => map.remove(paymentId);

  @override
  Future<void> clear() async => map.clear();

  @override
  Future<void> removePost(String postId) async {
    for (final l in map.values) {
      l.remove(postId);
    }
  }
}

/// Every social repository faked, signed in as [me].
class SocialFakes {
  final friends = FakeFriendsRepository();
  final groups = FakeGroupsRepository();
  final leaderboard = FakeLeaderboardRepository();
  final posts = FakePostsRepository();
  final uploader = FakeUploader();
  final pusher = FakePusher();
  final links = MemoryPostLinks();

  /// A real link store instead of [links] (its writes can race).
  PostLinksRepository? storedLinks;
  final shared = <String>[];
  String? me = 'me';
  bool online = true;

  List<Override> get overrides => [
    onlineFeaturesEnabledProvider.overrideWith((_) => online),
    currentUserIdProvider.overrideWith((_) => me),
    friendsRepositoryProvider.overrideWithValue(friends),
    groupsRepositoryProvider.overrideWithValue(groups),
    leaderboardRepositoryProvider.overrideWithValue(leaderboard),
    postsRepositoryProvider.overrideWithValue(posts),
    photoUploaderProvider.overrideWithValue(uploader),
    paymentPusherProvider.overrideWithValue(pusher),
    postLinksRepositoryProvider.overrideWithValue(storedLinks ?? links),
    textShareProvider.overrideWithValue((t) async => shared.add(t)),
  ];
}
