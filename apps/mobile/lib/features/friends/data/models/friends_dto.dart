import '../../../../core/network/social_json.dart';
import '../../domain/entities/friends.dart';

/// Wire models of the friends routes. Field names are those of the contract
/// schemas, checked by test/core/network/contract_test.dart.
abstract final class FriendsDto {
  static const friendSchema = 'FriendDto';
  static const friendFields = ['user', 'since'];
  static const requestSchema = 'FriendRequestDto';
  static const requestFields = [
    'id',
    'direction',
    'user',
    'status',
    'createdAt',
    'expiresAt',
  ];
  static const blockSchema = 'BlockDto';
  static const blockFields = ['user', 'blockedAt'];
  static const friendCodeSchema = 'FriendCodeDto';
  static const friendCodeFields = ['friendCode', 'link'];
  static const createRequestSchema = 'CreateFriendRequestDto';
  static const createBlockSchema = 'CreateBlockDto';

  static Friend friend(Map<String, Object?> j) => Friend(
    user: SocialJson.user(j['user']),
    since: SocialJson.time(j['since']),
  );

  static FriendRequest request(Map<String, Object?> j) => FriendRequest(
    id: j['id']! as String,
    direction: RequestDirection.fromWire(j['direction']! as String),
    user: SocialJson.user(j['user']),
    status: FriendRequestStatus.fromWire(j['status']! as String),
    createdAt: SocialJson.time(j['createdAt']),
    expiresAt: SocialJson.time(j['expiresAt']),
  );

  static BlockedUser block(Map<String, Object?> j) => BlockedUser(
    user: SocialJson.user(j['user']),
    blockedAt: SocialJson.time(j['blockedAt']),
  );

  static FriendCode friendCode(Map<String, Object?> j) =>
      FriendCode(code: j['friendCode']! as String, link: j['link']! as String);

  /// POST /v1/friend-requests: `{username}` or `{friendCode}`.
  static Map<String, Object?> createByUsername(String username) => {
    'username': username,
  };
  static Map<String, Object?> createByCode(String code) => {'friendCode': code};

  static Map<String, Object?> createBlock(String userId) => {'userId': userId};
}
