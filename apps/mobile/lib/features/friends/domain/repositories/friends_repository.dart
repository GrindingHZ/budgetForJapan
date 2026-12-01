import '../entities/friends.dart';
import '../entities/user_summary.dart';

/// Friends, requests and blocks (spec 13.4, BR-FRD-01..04). Every call throws
/// a `Failure` (ApiFailure with the contract code, or NetworkFailure).
abstract interface class FriendsRepository {
  /// All friends, by display name.
  Future<List<Friend>> friends();

  /// Pending requests, newest first.
  Future<List<FriendRequest>> requests(RequestDirection direction);

  /// Exact username search, ignoring case (BR-FRD-01). Null: no such user.
  Future<UserSummary?> findByUsername(String username);

  Future<FriendRequest> sendToUsername(String username);

  /// [code] is the bare friend code or the `bolui://friend/<code>` link.
  Future<FriendRequest> sendToCode(String code);

  Future<FriendRequest> accept(String requestId);

  Future<FriendRequest> decline(String requestId);

  /// Cancels the caller's own pending request.
  Future<void> cancel(String requestId);

  /// BR-FRD-03: silent, idempotent.
  Future<void> removeFriend(String userId);

  Future<List<BlockedUser>> blocks();

  Future<void> block(String userId);

  Future<void> unblock(String userId);

  Future<FriendCode> myFriendCode();
}
