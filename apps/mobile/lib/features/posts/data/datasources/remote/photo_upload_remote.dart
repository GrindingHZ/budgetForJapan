import 'package:dio/dio.dart';

import '../../../../../core/network/api_client.dart';
import '../../../domain/entities/post.dart';
import '../../../domain/repositories/posts_repository.dart';

/// TR-MED-01: a multipart/form-data POST to the pre-signed URL: every field
/// unchanged, then the file as `file` (last). It uses its own dio without
/// the BoLui auth headers: the URL is S3 (LocalStack in dev), not the API.
class PresignedPhotoUploader implements PhotoUploader {
  PresignedPhotoUploader(this._dio);

  final Dio _dio;

  /// A dio for pre-signed uploads (TR-NET-09 upload timeouts).
  static Dio buildDio({HttpClientAdapter? adapter}) {
    final dio = Dio(
      BaseOptions(
        connectTimeout: ApiTimeouts.connect,
        sendTimeout: ApiTimeouts.upload,
        receiveTimeout: ApiTimeouts.upload,
        responseType: ResponseType.plain,
      ),
    );
    if (adapter != null) dio.httpClientAdapter = adapter;
    return dio;
  }

  @override
  Future<void> upload(PhotoUploadTicket ticket, PreparedPhoto photo) =>
      guardApi(() async {
        final ext = photo.contentType == 'image/png' ? 'png' : 'jpg';
        final form = FormData();
        for (final e in ticket.fields.entries) {
          form.fields.add(MapEntry(e.key, e.value));
        }
        form.files.add(
          MapEntry(
            'file',
            MultipartFile.fromBytes(
              photo.bytes,
              filename: 'photo.$ext',
              contentType: DioMediaType.parse(photo.contentType),
            ),
          ),
        );
        await _dio.post<Object?>(
          ticket.url,
          data: form,
          options: Options(
            sendTimeout: ApiTimeouts.upload,
            receiveTimeout: ApiTimeouts.upload,
            contentType: 'multipart/form-data',
          ),
        );
      });
}
