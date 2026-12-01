import 'package:dio/dio.dart';

import '../../../../../core/network/api_client.dart';
import '../../../../../core/network/api_paths.dart';
import '../../../domain/entities/auth_session.dart';
import '../../../domain/entities/me.dart';
import '../../models/me_dto.dart';

/// The users routes (spec 13.4). Every call throws a `Failure` on error.
class AccountRemote {
  AccountRemote(this._dio);

  final Dio _dio;

  Future<Me> me() => guardApi(() async {
    final r = await _dio.get<Map<String, Object?>>(ApiEndpoints.getMe.path());
    return MeDto.fromJson(r.data!).toEntity();
  });

  Future<Me> update(UpdateMeDto body) => guardApi(() async {
    final r = await _dio.patch<Map<String, Object?>>(
      ApiEndpoints.updateMe.path(),
      data: body.toJson(),
    );
    return MeDto.fromJson(r.data!).toEntity();
  });

  Future<UsernameAvailability> usernameAvailable(String u) =>
      guardApi(() async {
        final r = await _dio.get<Map<String, Object?>>(
          ApiEndpoints.usernameAvailable.path(),
          queryParameters: {'u': u},
        );
        return UsernameAvailabilityDto.parse(r.data!);
      });

  Future<void> deleteMe() => guardApi(() async {
    await _dio.delete<Object?>(ApiEndpoints.deleteMe.path());
  });

  /// TR-AUT-02: public route of a dev server (no auth headers).
  Future<List<DevUser>> devUsers() => guardApi(() async {
    final r = await _dio.get<Map<String, Object?>>(
      ApiEndpoints.devUsers.path(),
      options: Options(extra: {ApiExtra.noAuth: true}),
    );
    return DevUsersDto.parse(r.data!);
  });
}
