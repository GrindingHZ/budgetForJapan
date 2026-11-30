import 'package:dio/dio.dart';

import '../../../../../core/network/api_client.dart';
import '../../../../../core/network/social_endpoints.dart';
import '../../../../../core/network/social_json.dart';
import '../../../domain/entities/group.dart';
import '../../models/groups_dto.dart';

/// The groups routes (spec 13.4). Every call throws a `Failure` on error.
class GroupsRemote {
  GroupsRemote(this._dio);

  final Dio _dio;

  Future<List<GroupSummary>> list() => guardApi(() async {
    final r = await _dio.get<Map<String, Object?>>(
      SocialEndpoints.listGroups.path(),
    );
    return SocialJson.items(r.data!).map(GroupsDto.summary).toList();
  });

  Future<GroupDetail> create(String name) => guardApi(() async {
    final r = await _dio.post<Map<String, Object?>>(
      SocialEndpoints.createGroup.path(),
      data: GroupsDto.create(name),
    );
    return GroupsDto.group(r.data!);
  });

  Future<GroupDetail> get(String id) => guardApi(() async {
    final r = await _dio.get<Map<String, Object?>>(
      SocialEndpoints.getGroup.path({'id': id}),
    );
    return GroupsDto.group(r.data!);
  });

  Future<GroupDetail> rename(String id, String name) => guardApi(() async {
    final r = await _dio.patch<Map<String, Object?>>(
      SocialEndpoints.renameGroup.path({'id': id}),
      data: GroupsDto.rename(name),
    );
    return GroupsDto.group(r.data!);
  });

  Future<GroupDetail> newCode(String id) => guardApi(() async {
    final r = await _dio.post<Map<String, Object?>>(
      SocialEndpoints.newGroupCode.path({'id': id}),
    );
    return GroupsDto.group(r.data!);
  });

  Future<JoinRequest> join(String code) => guardApi(() async {
    final r = await _dio.post<Map<String, Object?>>(
      SocialEndpoints.createJoinRequest.path(),
      data: GroupsDto.join(code),
    );
    return GroupsDto.joinRequest(r.data!);
  });

  Future<List<JoinRequest>> joinRequests(String groupId) => guardApi(() async {
    final out = <JoinRequest>[];
    String? cursor;
    for (var guard = 0; guard < 20; guard++) {
      final r = await _dio.get<Map<String, Object?>>(
        SocialEndpoints.listJoinRequests.path({'id': groupId}),
        queryParameters: {'limit': 50, 'cursor': ?cursor},
      );
      out.addAll(SocialJson.items(r.data!).map(GroupsDto.joinRequest));
      cursor = SocialJson.nextCursor(r.data!);
      if (cursor == null) break;
    }
    return out;
  });

  Future<JoinRequest> approve(String id) => guardApi(() async {
    final r = await _dio.post<Map<String, Object?>>(
      SocialEndpoints.approveJoinRequest.path({'id': id}),
    );
    return GroupsDto.joinRequest(r.data!);
  });

  Future<JoinRequest> decline(String id) => guardApi(() async {
    final r = await _dio.post<Map<String, Object?>>(
      SocialEndpoints.declineJoinRequest.path({'id': id}),
    );
    return GroupsDto.joinRequest(r.data!);
  });

  Future<void> removeMember(String groupId, String userId) =>
      guardApi(() async {
        await _dio.delete<Object?>(
          SocialEndpoints.removeMember.path({'id': groupId, 'userId': userId}),
        );
      });

  Future<List<RemovedNotice>> notices() => guardApi(() async {
    final r = await _dio.get<Map<String, Object?>>(
      SocialEndpoints.notices.path(),
    );
    return [for (final j in SocialJson.items(r.data!)) ?GroupsDto.notice(j)];
  });
}
