import 'package:dio/dio.dart';

import '../../../../../core/network/api_paths.dart';
import '../../../domain/entities/suggestion_inputs.dart';
import '../../../domain/repositories/suggestion_repositories.dart';
import '../../models/lookup_dto.dart';

/// POST /v1/suggestions/lookup on the app's API dio (TR-SUG-03, ADR 0004).
/// Errors are thrown as they are; the lookup service keeps the queue on error.
class DioSuggestionLookupApi implements SuggestionLookupApi {
  DioSuggestionLookupApi(this._dio);

  /// In [ApiEndpoints.all], checked against the contract.
  static const endpoint = ApiEndpoints.suggestionsLookup;

  final Dio _dio;

  @override
  Future<List<LookupAnswer>> lookup(List<LookupItem> items) async {
    if (items.isEmpty) return const [];
    final res = await _dio.post<Object?>(
      endpoint.path(),
      data: LookupDto.request(items),
    );
    return LookupDto.response(res.data);
  }
}
