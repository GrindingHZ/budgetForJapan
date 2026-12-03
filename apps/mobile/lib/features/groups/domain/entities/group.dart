import '../../../friends/domain/entities/user_summary.dart';

/// One of my groups in the list (BR-GRP-01).
class GroupSummary {
  const GroupSummary({
    required this.id,
    required this.name,
    required this.code,
    required this.ownerId,
    required this.isOwner,
    required this.memberCount,
    required this.joinedAt,
  });

  final String id;
  final String name;

  /// `GRP-7KQ2` (BR-GRP-02).
  final String code;
  final String ownerId;
  final bool isOwner;
  final int memberCount;
  final DateTime joinedAt;
}

class GroupMember {
  const GroupMember({
    required this.user,
    required this.joinedAt,
    required this.isOwner,
  });

  final UserSummary user;
  final DateTime joinedAt;
  final bool isOwner;
}

/// One group with its members (members only).
class GroupDetail {
  const GroupDetail({
    required this.id,
    required this.name,
    required this.code,
    required this.ownerId,
    required this.isOwner,
    required this.memberCount,
    required this.maxMembers,
    required this.members,
    required this.pendingRequestCount,
    required this.codeCreatedAt,
    this.createdAt,
  });

  final String id;
  final String name;
  final String code;
  final String ownerId;
  final bool isOwner;
  final int memberCount;
  final int maxMembers;
  final List<GroupMember> members;

  /// Owner only; null for other members.
  final int? pendingRequestCount;
  final DateTime codeCreatedAt;

  /// When the group was made (the leaderboard offers months from then).
  final DateTime? createdAt;
}

enum JoinRequestStatus {
  pending,
  approved,
  declined,
  cancelled,
  expired;

  static JoinRequestStatus fromWire(String v) =>
      values.firstWhere((e) => e.name == v, orElse: () => pending);
}

/// A request to join a group (BR-GRP-03).
class JoinRequest {
  const JoinRequest({
    required this.id,
    required this.groupId,
    required this.groupName,
    required this.user,
    required this.status,
    required this.createdAt,
    required this.expiresAt,
  });

  final String id;
  final String groupId;
  final String groupName;
  final UserSummary user;
  final JoinRequestStatus status;
  final DateTime createdAt;
  final DateTime expiresAt;
}

/// BR-GRP-05: "You were removed from `<group>`", shown once.
class RemovedNotice {
  const RemovedNotice({
    required this.id,
    required this.groupName,
    required this.message,
  });

  final String id;
  final String groupName;
  final String message;
}
