import 'package:dio/dio.dart';

import '../../../../../core/error/failure.dart';
import '../../../../../core/network/api_client.dart';
import '../../../../../core/network/api_paths.dart';
import '../../../domain/entities/sync_models.dart';
import '../../../domain/repositories/sync_repositories.dart';
import '../../models/sync_dto.dart';

/// [SyncApi] over the app dio.
class SyncRemote implements SyncApi {
  SyncRemote(this._dio);

  final Dio _dio;

  @override
  Future<List<PushResult>> push(String deviceId, List<OutboxEntry> changes) =>
      guardApi(() async {
        final r = await _dio.post<Map<String, Object?>>(
          ApiEndpoints.syncPush.path(),
          data: SyncDto.pushBody(deviceId, changes),
          // TR-SYN / TC-SYN-02: the same change twice is idempotent, so a
          // lost response may be sent again (TR-NET-09).
          options: Options(extra: {ApiExtra.idempotent: true}),
        );
        final results = SyncDto.pushResponse(r.data!);
        if (results.length != changes.length) {
          throw const UnexpectedFailure(
            'push results do not match the changes',
          );
        }
        return results;
      });

  @override
  Future<PullPage> pull({String? since, required int limit}) =>
      guardApi(() async {
        final r = await _dio.get<Map<String, Object?>>(
          ApiEndpoints.syncPull.path(),
          queryParameters: {'since': ?since, 'limit': limit},
        );
        return SyncDto.pullResponse(r.data!);
      });

  @override
  Future<void> putDevice(
    String deviceId, {
    String? fcmToken,
    required String appVersion,
  }) => guardApi(() async {
    await _dio.put<Object?>(
      ApiEndpoints.putDevice.path({'deviceId': deviceId}),
      data: SyncDto.putDevice(fcmToken: fcmToken, appVersion: appVersion),
    );
  });

  @override
  Future<void> deleteDevice(String deviceId) => guardApi(() async {
    await _dio.delete<Object?>(
      ApiEndpoints.deleteDevice.path({'deviceId': deviceId}),
    );
  });
}
