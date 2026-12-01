import '../entities/group.dart';

/// Groups and join requests (spec 13.4, BR-GRP-01..05). Every call throws a
/// `Failure` on error.
abstract interface class GroupsRepository {
  /// My groups (at most 5).
  Future<List<GroupSummary>> myGroups();

  Future<GroupDetail> create(String name);

  Future<GroupDetail> group(String id);

  /// Owner only.
  Future<GroupDetail> rename(String id, String name);

  /// Owner only: the old code stops working (TC-GRP-08).
  Future<GroupDetail> newCode(String id);

  /// Ask to join with a code (any case, `GRP-` optional).
  Future<JoinRequest> requestToJoin(String code);

  /// Owner only: the pending requests of a group.
  Future<List<JoinRequest>> joinRequests(String groupId);

  Future<JoinRequest> approve(String requestId);

  Future<JoinRequest> decline(String requestId);

  /// Removes [userId] (owner), or leaves when it is the caller's own id.
  Future<void> removeMember(String groupId, String userId);

  /// BR-GRP-05: the removed notices. The server consumes them, so each one
  /// comes once.
  Future<List<RemovedNotice>> takeNotices();
}
