import 'package:dio/dio.dart';

import '../../../../../core/network/api_paths.dart';
import '../../../domain/entities/capture_template.dart';
import '../../../domain/repositories/template_repositories.dart';
import '../../models/templates_dto.dart';

/// GET /v1/capture/templates and POST /v1/capture/feedback on the app's API
/// dio (ADR 0025, ADR 0004). Errors are thrown as they are.
class DioCaptureTemplatesApi implements CaptureTemplatesApi {
  DioCaptureTemplatesApi(this._dio);

  final Dio _dio;

  @override
  Future<TemplateUpdate> templates({String? since}) async {
    final res = await _dio.get<Object?>(
      ApiEndpoints.captureTemplates.path(),
      queryParameters: {'since': ?since},
    );
    return TemplatesDto.response(res.data);
  }

  @override
  Future<void> feedback(List<TemplateVote> items) async {
    if (items.isEmpty) return;
    await _dio.post<Object?>(
      ApiEndpoints.captureFeedback.path(),
      data: TemplatesDto.feedback(items),
    );
  }
}
