import '../../../../core/network/social_json.dart';
import '../../domain/entities/group.dart';

/// Wire models of the groups routes (contract schemas, checked by the
/// contract test).
abstract final class GroupsDto {
  static const summarySchema = 'GroupSummaryDto';
  static const summaryFields = [
    'id',
    'name',
    'code',
    'ownerId',
    'isOwner',
    'memberCount',
    'joinedAt',
  ];
  static const groupSchema = 'GroupDto';
  static const groupFields = [
    'id',
    'name',
    'code',
    'ownerId',
    'isOwner',
    'memberCount',
    'maxMembers',
    'members',
    'pendingRequestCount',
    'codeCreatedAt',
    'createdAt',
  ];
  static const memberSchema = 'GroupMemberDto';
  static const memberFields = ['user', 'joinedAt', 'isOwner'];
  static const joinRequestSchema = 'JoinRequestDto';
  static const joinRequestFields = [
    'id',
    'groupId',
    'groupName',
    'user',
    'status',
    'createdAt',
    'expiresAt',
  ];
  static const noticeSchema = 'NoticeDto';
  static const noticeFields = ['id', 'kind', 'groupName', 'message'];
  static const createSchema = 'CreateGroupDto';
  static const renameSchema = 'RenameGroupDto';
  static const createJoinSchema = 'CreateJoinRequestDto';

  static GroupSummary summary(Map<String, Object?> j) => GroupSummary(
    id: j['id']! as String,
    name: j['name']! as String,
    code: j['code']! as String,
    ownerId: j['ownerId']! as String,
    isOwner: (j['isOwner'] as bool?) ?? false,
    memberCount: (j['memberCount'] as num?)?.toInt() ?? 0,
    joinedAt: SocialJson.time(j['joinedAt']),
  );

  static GroupMember member(Map<String, Object?> j) => GroupMember(
    user: SocialJson.user(j['user']),
    joinedAt: SocialJson.time(j['joinedAt']),
    isOwner: (j['isOwner'] as bool?) ?? false,
  );

  static GroupDetail group(Map<String, Object?> j) => GroupDetail(
    id: j['id']! as String,
    name: j['name']! as String,
    code: j['code']! as String,
    ownerId: j['ownerId']! as String,
    isOwner: (j['isOwner'] as bool?) ?? false,
    memberCount: (j['memberCount'] as num?)?.toInt() ?? 0,
    maxMembers: (j['maxMembers'] as num?)?.toInt() ?? 10,
    members: [
      for (final m in (j['members'] as List?) ?? const [])
        member((m as Map).cast<String, Object?>()),
    ],
    pendingRequestCount: (j['pendingRequestCount'] as num?)?.toInt(),
    codeCreatedAt: SocialJson.time(j['codeCreatedAt']),
    createdAt: j['createdAt'] == null ? null : SocialJson.time(j['createdAt']),
  );

  static JoinRequest joinRequest(Map<String, Object?> j) => JoinRequest(
    id: j['id']! as String,
    groupId: j['groupId']! as String,
    groupName: (j['groupName'] as String?) ?? '',
    user: SocialJson.user(j['user']),
    status: JoinRequestStatus.fromWire(j['status']! as String),
    createdAt: SocialJson.time(j['createdAt']),
    expiresAt: SocialJson.time(j['expiresAt']),
  );

  static RemovedNotice? notice(Map<String, Object?> j) =>
      j['kind'] == 'removed_from_group'
      ? RemovedNotice(
          id: (j['id'] as String?) ?? '',
          groupName: (j['groupName'] as String?) ?? '',
          message: (j['message'] as String?) ?? '',
        )
      : null;

  static Map<String, Object?> create(String name) => {'name': name};
  static Map<String, Object?> rename(String name) => {'name': name};
  static Map<String, Object?> join(String code) => {'code': code};
}
