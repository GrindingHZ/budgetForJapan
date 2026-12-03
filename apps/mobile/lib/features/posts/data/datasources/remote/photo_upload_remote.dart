import 'package:flutter/foundation.dart';

import 'package:dio/dio.dart';

import '../../../../../core/network/api_client.dart';
import '../../../domain/entities/post.dart';
import '../../../domain/repositories/posts_repository.dart';

/// TR-MED-01: a PUT of the photo bytes to the pre-signed URL with exactly the
/// headers the API gave. It uses its own dio without the BoLui auth headers:
/// the URL is the storage service, not the API.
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
        try {
          await _put(ticket, photo);
        } on DioException catch (e) {
          // The storage's reply names the cause (NoSuchBucket, a wrong
          // endpoint...). The URL is signed, so it is never logged.
          final body = '${e.response?.data ?? ''}';
          debugPrint(
            'Photo upload failed: ${e.response?.statusCode ?? e.type.name} '
            '${body.length > 300 ? body.substring(0, 300) : body}',
          );
          rethrow;
        }
      });

  Future<void> _put(PhotoUploadTicket ticket, PreparedPhoto photo) async {
    await _dio.put<Object?>(
      ticket.url,
      // A plain List would be sent as JSON.
      data: Uint8List.fromList(photo.bytes),
      options: Options(
        headers: ticket.headers,
        sendTimeout: ApiTimeouts.upload,
        receiveTimeout: ApiTimeouts.upload,
      ),
    );
  }
}
