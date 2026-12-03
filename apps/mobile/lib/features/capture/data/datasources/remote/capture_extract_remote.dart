import 'package:dio/dio.dart';

import '../../../../../core/network/api_paths.dart';
import '../../../domain/entities/ai_reading.dart';
import '../../../domain/repositories/ai_reading_repositories.dart';
import '../../models/extract_dto.dart';

/// POST /v1/capture/extract on the app's API dio (BR-AIX, ADR 0004). Errors
/// are thrown as they are, 503 AI_UNAVAILABLE included: the drain counts a
/// failed try and the card keeps its regex reading.
class DioCaptureExtractApi implements CaptureExtractApi {
  DioCaptureExtractApi(this._dio);

  static const endpoint = ApiEndpoints.captureExtract;

  final Dio _dio;

  @override
  Future<Map<String, AiReading>> extract(List<ExtractItem> items) async {
    if (items.isEmpty) return const {};
    final res = await _dio.post<Object?>(
      endpoint.path(),
      data: ExtractDto.request(items),
    );
    return ExtractDto.response(res.data);
  }
}
