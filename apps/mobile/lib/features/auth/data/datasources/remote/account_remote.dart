import 'package:dio/dio.dart';

import '../../../../../core/network/api_client.dart';
import '../../../../../core/network/api_paths.dart';
import '../../../../posts/domain/entities/post.dart';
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

  /// POST /v1/media/avatar: a pre-signed PUT for a profile photo.
  Future<PhotoUploadTicket> avatarUpload(String contentType, int size) =>
      guardApi(() async {
        final r = await _dio.post<Map<String, Object?>>(
          ApiEndpoints.avatarUpload.path(),
          data: MeDto.avatarUploadRequest(contentType, size),
        );
        return MeDto.avatarTicket(r.data!);
      });

  /// PUT /v1/me/avatar with the uploaded key.
  Future<Me> setAvatar(String photoKey) => guardApi(() async {
    final r = await _dio.put<Map<String, Object?>>(
      ApiEndpoints.setAvatar.path(),
      data: MeDto.setAvatar(photoKey),
    );
    return MeDto.fromJson(r.data!).toEntity();
  });

  /// DELETE /v1/me/avatar.
  Future<Me> removeAvatar() => guardApi(() async {
    final r = await _dio.delete<Map<String, Object?>>(
      ApiEndpoints.removeAvatar.path(),
    );
    return MeDto.fromJson(r.data!).toEntity();
  });

  /// POST /v1/me/reset: the server deletes all my data but the account and
  /// returns the profile as it is now (no photo).
  Future<Me> resetMyData() => guardApi(() async {
    final r = await _dio.post<Map<String, Object?>>(
      ApiEndpoints.resetMyData.path(),
    );
    return MeDto.fromJson(
      (r.data!['me']! as Map).cast<String, Object?>(),
    ).toEntity();
  });

  Future<void> deleteMe() => guardApi(() async {
    await _dio.delete<Object?>(ApiEndpoints.deleteMe.path());
  });
}
