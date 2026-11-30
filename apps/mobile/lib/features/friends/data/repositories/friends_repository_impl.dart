import '../../domain/entities/friends.dart';
import '../../domain/entities/user_summary.dart';
import '../../domain/repositories/friends_repository.dart';
import '../datasources/remote/friends_remote.dart';
import '../models/friends_dto.dart';

class FriendsRepositoryImpl implements FriendsRepository {
  FriendsRepositoryImpl(this._remote);

  final FriendsRemote _remote;

  @override
  Future<List<Friend>> friends() => _remote.friends();

  @override
  Future<List<FriendRequest>> requests(RequestDirection direction) =>
      _remote.requests(direction);

  @override
  Future<UserSummary?> findByUsername(String username) {
    final u = username.trim();
    if (u.isEmpty) return Future.value(null);
    return _remote.search(u);
  }

  @override
  Future<FriendRequest> sendToUsername(String username) =>
      _remote.create(FriendsDto.createByUsername(username.trim()));

  @override
  Future<FriendRequest> sendToCode(String code) =>
      _remote.create(FriendsDto.createByCode(code.trim()));

  @override
  Future<FriendRequest> accept(String requestId) => _remote.accept(requestId);

  @override
  Future<FriendRequest> decline(String requestId) => _remote.decline(requestId);

  @override
  Future<void> cancel(String requestId) => _remote.cancel(requestId);

  @override
  Future<void> removeFriend(String userId) => _remote.removeFriend(userId);

  @override
  Future<List<BlockedUser>> blocks() => _remote.blocks();

  @override
  Future<void> block(String userId) => _remote.block(userId);

  @override
  Future<void> unblock(String userId) => _remote.unblock(userId);

  @override
  Future<FriendCode> myFriendCode() => _remote.friendCode();
}
