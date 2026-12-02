import 'package:dio/dio.dart';

import '../../../../../core/network/api_client.dart';
import '../../../../../core/network/api_paths.dart';
import '../../../domain/entities/notification_settings.dart';
import '../../../domain/repositories/notification_settings_repository.dart';
import '../../models/notification_settings_dto.dart';

class NotificationSettingsRemote implements NotificationSettingsRepository {
  NotificationSettingsRemote(this._dio);

  final Dio _dio;

  @override
  Future<NotificationSettings> get() => guardApi(() async {
    final r = await _dio.get<Map<String, Object?>>(
      ApiEndpoints.getNotificationSettings.path(),
    );
    return NotificationSettingsDto.parse(r.data!);
  });

  @override
  Future<NotificationSettings> update(Map<NotificationEvent, bool> changes) =>
      guardApi(() async {
        final r = await _dio.patch<Map<String, Object?>>(
          ApiEndpoints.updateNotificationSettings.path(),
          data: NotificationSettingsDto.patch(changes),
        );
        return NotificationSettingsDto.parse(r.data!);
      });
}
