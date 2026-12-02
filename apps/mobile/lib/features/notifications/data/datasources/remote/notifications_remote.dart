import 'package:dio/dio.dart';

import '../../../../../core/network/api_client.dart';
import '../../../../../core/network/api_paths.dart';
import '../../../domain/entities/app_notification.dart';
import '../../models/app_notification_dto.dart';

class NotificationsRemote {
  NotificationsRemote(this._dio);

  final Dio _dio;

  Future<NotificationPage> list({String? after, required int limit}) =>
      guardApi(() async {
        final r = await _dio.get<Map<String, Object?>>(
          ApiEndpoints.listNotifications.path(),
          queryParameters: {'after': ?after, 'limit': limit},
        );
        return AppNotificationDto.page(r.data!);
      });
}
