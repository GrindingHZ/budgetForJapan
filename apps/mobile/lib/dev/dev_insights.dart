import 'package:dio/dio.dart';

import '../core/network/api_client.dart';
import '../core/network/api_paths.dart';
import '../features/insights/data/models/insight_dto.dart';
import '../features/insights/domain/entities/insight.dart';

/// Dev only (E2E-10): POST /v1/dev/insights/{month}/generate builds (or
/// rebuilds) the caller's insight for [month] now. The route exists only on
/// `AUTH_MODE=dev` servers. Reached through `devGenerateInsight`
/// (lib/dev/dev_only.dart) behind `Env.isDevBuild`, so staging and prod
/// builds do not contain it.
Future<GenerateResult> generateInsightNow(Dio dio, String month) =>
    guardApi(() async {
      final r = await dio.post<Map<String, Object?>>(
        ApiEndpoints.devGenerateInsight.path({'month': month}),
      );
      return InsightDto.generate(r.data!);
    });
