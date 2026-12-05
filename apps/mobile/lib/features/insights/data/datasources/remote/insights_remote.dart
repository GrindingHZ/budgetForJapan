import 'package:dio/dio.dart';

import '../../../../../core/network/api_client.dart';
import '../../../../../core/network/api_paths.dart';
import '../../../domain/entities/insight.dart';
import '../../../domain/repositories/insights_repository.dart';
import '../../models/insight_dto.dart';

/// GET /v1/insights, /v1/insights/{month} and POST
/// /v1/insights/{month}/generate on the app's API dio.
class InsightsRemote implements InsightsRepository {
  InsightsRemote(this._dio);

  final Dio _dio;

  @override
  Future<InsightPage> list({String? cursor, int limit = 20}) =>
      guardApi(() async {
        final r = await _dio.get<Map<String, Object?>>(
          ApiEndpoints.listInsights.path(),
          queryParameters: {'cursor': ?cursor, 'limit': limit},
        );
        return InsightDto.page(r.data!);
      });

  @override
  Future<Insight> month(String month) => guardApi(() async {
    final r = await _dio.get<Map<String, Object?>>(
      ApiEndpoints.getInsight.path({'month': month}),
    );
    return InsightDto.insight(r.data!);
  });

  @override
  Future<GeneratedInsight> generate(String month) => guardApi(() async {
    final r = await _dio.post<Map<String, Object?>>(
      ApiEndpoints.generateInsight.path({'month': month}),
      options: Options(receiveTimeout: ApiTimeouts.ai),
    );
    return InsightDto.generated(r.data!);
  });
}
