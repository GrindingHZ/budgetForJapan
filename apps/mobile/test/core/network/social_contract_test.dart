import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/network/api_paths.dart';
import 'package:bolui/core/network/social_endpoints.dart';
import 'package:bolui/core/network/social_json.dart';
import 'package:bolui/features/friends/data/models/friends_dto.dart';
import 'package:bolui/features/groups/data/models/groups_dto.dart';
import 'package:bolui/features/leaderboard/data/models/leaderboard_dto.dart';
import 'package:bolui/features/posts/data/models/posts_dto.dart';
import 'package:bolui/features/posts/domain/entities/post.dart';

/// ADR 0004 for the social routes: endpoints, query parameters and DTO field
/// names against packages/api-contract/openapi.json.
void main() {
  final spec =
      jsonDecode(
            File('../../packages/api-contract/openapi.json').readAsStringSync(),
          )
          as Map<String, Object?>;
  final paths = (spec['paths']! as Map).cast<String, Map<String, Object?>>();
  final schemas = ((spec['components']! as Map)['schemas']! as Map)
      .cast<String, Map<String, Object?>>();
  Set<String> props(String s) =>
      ((schemas[s] ?? (throw StateError('No schema $s')))['properties']
                  as Map? ??
              const {})
          .keys
          .cast<String>()
          .toSet();
  Set<String> required(String s) =>
      ((schemas[s]!['required'] as List?) ?? const []).cast<String>().toSet();
  Set<String> query(ApiEndpoint e) => {
    for (final p
        in (paths[e.template]![e.method.toLowerCase()]! as Map)['parameters']
                as List? ??
            const [])
      if ((p as Map)['in'] == 'query') p['name'] as String,
  };

  test(
    'every social endpoint is registered in ApiEndpoints.all and exists',
    () {
      expect(ApiEndpoints.all, containsAll(SocialEndpoints.all));
      for (final e in SocialEndpoints.all) {
        expect(
          paths[e.template]?.containsKey(e.method.toLowerCase()),
          isTrue,
          reason: '$e',
        );
      }
    },
  );

  test('the query parameters the social remotes send', () {
    expect(query(SocialEndpoints.searchUsers), contains('username'));
    expect(
      query(SocialEndpoints.listFriendRequests),
      containsAll(['direction', 'cursor', 'limit']),
    );
    for (final e in [
      SocialEndpoints.listFriends,
      SocialEndpoints.listBlocks,
      SocialEndpoints.listJoinRequests,
      SocialEndpoints.feed,
      SocialEndpoints.myPosts,
      SocialEndpoints.reactors,
    ]) {
      expect(query(e), containsAll(['cursor', 'limit']), reason: '$e');
    }
    expect(query(SocialEndpoints.leaderboard), containsAll(['month', 'tab']));
  });

  test('friends DTO field names', () {
    expect(
      props(SocialJson.userSummarySchema),
      SocialJson.userSummaryFields.toSet(),
    );
    expect(
      props(FriendsDto.friendSchema),
      containsAll(FriendsDto.friendFields),
    );
    expect(
      props(FriendsDto.requestSchema),
      containsAll(FriendsDto.requestFields),
    );
    expect(props(FriendsDto.blockSchema), containsAll(FriendsDto.blockFields));
    expect(
      props(FriendsDto.friendCodeSchema),
      containsAll(FriendsDto.friendCodeFields),
    );
    expect(
      props(FriendsDto.createRequestSchema),
      containsAll([
        ...FriendsDto.createByUsername('a').keys,
        ...FriendsDto.createByCode('b').keys,
      ]),
    );
    expect(
      props(FriendsDto.createBlockSchema),
      FriendsDto.createBlock('u').keys.toSet(),
    );
  });

  test('groups DTO field names', () {
    expect(
      props(GroupsDto.summarySchema),
      containsAll(GroupsDto.summaryFields),
    );
    expect(props(GroupsDto.groupSchema), containsAll(GroupsDto.groupFields));
    expect(props(GroupsDto.memberSchema), containsAll(GroupsDto.memberFields));
    expect(
      props(GroupsDto.joinRequestSchema),
      containsAll(GroupsDto.joinRequestFields),
    );
    expect(props(GroupsDto.noticeSchema), containsAll(GroupsDto.noticeFields));
    expect(props(GroupsDto.createSchema), GroupsDto.create('x').keys.toSet());
    expect(props(GroupsDto.renameSchema), GroupsDto.rename('x').keys.toSet());
    expect(props(GroupsDto.createJoinSchema), GroupsDto.join('x').keys.toSet());
  });

  test('leaderboard DTO field names', () {
    expect(props(LeaderboardDto.schema), containsAll(LeaderboardDto.fields));
    expect(
      props(LeaderboardDto.entrySchema),
      containsAll(LeaderboardDto.entryFields),
    );
    expect(
      props(LeaderboardDto.tabSchema),
      containsAll(LeaderboardDto.tabFields),
    );
  });

  test('posts, reactions and media DTO field names', () {
    expect(props(PostsDto.postSchema), PostsDto.postFields.toSet());
    final create = PostsDto.create(
      id: 'i',
      paymentId: 'p',
      caption: 'c',
      photoKey: 'k',
      audience: const PostAudience(friends: true),
    );
    expect(props(PostsDto.createSchema), create.keys.toSet());
    expect(create.keys, containsAll(required(PostsDto.createSchema)));
    expect(
      props(PostsDto.audienceSchema),
      PostsDto.audience(const PostAudience(friends: true)).keys.toSet(),
    );
    expect(
      props(PostsDto.reactionStateSchema),
      PostsDto.reactionStateFields.toSet(),
    );
    expect(
      props(PostsDto.reactionCountsSchema),
      ReactionKind.values.map((k) => k.wire).toSet(),
    );
    expect(
      ((schemas[PostsDto.putReactionSchema]!['properties']! as Map)['kind']!
          as Map)['enum'],
      ReactionKind.values.map((k) => k.wire).toList(),
    );
    expect(
      props(PostsDto.putReactionSchema),
      PostsDto.putReaction(ReactionKind.like).keys.toSet(),
    );
    expect(props(PostsDto.reactorSchema), PostsDto.reactorFields.toSet());
    expect(
      props(PostsDto.uploadRequestSchema),
      PostsDto.uploadRequest('image/jpeg', 1).keys.toSet(),
    );
    expect(props(PostsDto.uploadSchema), PostsDto.uploadFields.toSet());
  });
}
