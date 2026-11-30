import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/social.dart';
import '../../domain/entities/group.dart';
import '../../domain/repositories/groups_repository.dart';

/// One group with its members (members only; 404 otherwise).
final groupDetailProvider = FutureProvider.autoDispose
    .family<GroupDetail, String>(
      (ref, id) => ref.watch(groupsRepositoryProvider).group(id),
    );

/// The pending join requests of a group (owner only).
final joinRequestsProvider = FutureProvider.autoDispose
    .family<List<JoinRequest>, String>(
      (ref, id) => ref.watch(groupsRepositoryProvider).joinRequests(id),
    );

/// The group actions (BR-GRP-01..04); each refreshes what it changed.
class GroupsActions {
  GroupsActions(this._ref);

  final Ref _ref;

  GroupsRepository get _repo => _ref.read(groupsRepositoryProvider);

  void _refresh([String? groupId]) {
    _ref.invalidate(myGroupsProvider);
    if (groupId != null) {
      _ref.invalidate(groupDetailProvider(groupId));
      _ref.invalidate(joinRequestsProvider(groupId));
    }
  }

  Future<GroupDetail> create(String name) async {
    final g = await _repo.create(name);
    _refresh();
    return g;
  }

  Future<JoinRequest> join(String code) => _repo.requestToJoin(code);

  Future<GroupDetail> rename(String id, String name) async {
    final g = await _repo.rename(id, name);
    _refresh(id);
    return g;
  }

  Future<GroupDetail> newCode(String id) async {
    final g = await _repo.newCode(id);
    _refresh(id);
    return g;
  }

  Future<JoinRequest> approve(String groupId, String requestId) async {
    try {
      return await _repo.approve(requestId);
    } finally {
      _refresh(groupId);
    }
  }

  Future<JoinRequest> decline(String groupId, String requestId) async {
    try {
      return await _repo.decline(requestId);
    } finally {
      _refresh(groupId);
    }
  }

  Future<void> removeMember(String groupId, String userId) async {
    await _repo.removeMember(groupId, userId);
    _refresh(groupId);
  }

  /// Leaves with my own id (the server hands the group over, BR-GRP-04).
  Future<void> leave(String groupId) async {
    final me = _ref.read(currentUserIdProvider);
    if (me == null) throw StateError('signed out');
    await _repo.removeMember(groupId, me);
    _ref.invalidate(myGroupsProvider);
  }
}

final groupsActionsProvider = Provider<GroupsActions>(GroupsActions.new);
