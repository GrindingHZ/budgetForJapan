import '../../domain/entities/group.dart';
import '../../domain/repositories/groups_repository.dart';
import '../../domain/rules/group_rules.dart';
import '../datasources/remote/groups_remote.dart';

class GroupsRepositoryImpl implements GroupsRepository {
  GroupsRepositoryImpl(this._remote);

  final GroupsRemote _remote;

  @override
  Future<List<GroupSummary>> myGroups() => _remote.list();

  @override
  Future<GroupDetail> create(String name) => _remote.create(name.trim());

  @override
  Future<GroupDetail> group(String id) => _remote.get(id);

  @override
  Future<GroupDetail> rename(String id, String name) =>
      _remote.rename(id, name.trim());

  @override
  Future<GroupDetail> newCode(String id) => _remote.newCode(id);

  @override
  Future<JoinRequest> requestToJoin(String code) =>
      _remote.join(GroupRules.normalizeCode(code) ?? code.trim());

  @override
  Future<List<JoinRequest>> joinRequests(String groupId) =>
      _remote.joinRequests(groupId);

  @override
  Future<JoinRequest> approve(String requestId) => _remote.approve(requestId);

  @override
  Future<JoinRequest> decline(String requestId) => _remote.decline(requestId);

  @override
  Future<void> removeMember(String groupId, String userId) =>
      _remote.removeMember(groupId, userId);

  @override
  Future<List<RemovedNotice>> takeNotices() => _remote.notices();
}
