import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// One request that left the phone.
class SpiedRequest {
  SpiedRequest(this.method, this.path, this.body, [this.query = const {}]);

  final String method;
  final String path;
  final Object? body;
  final Map<String, dynamic> query;
}

/// An HTTP spy: records every request dio sends and answers with [respond].
class HttpSpy implements HttpClientAdapter {
  HttpSpy({this.respond});

  final requests = <SpiedRequest>[];

  /// The JSON answer for one request. Throw to fail it. Null answers `{}`.
  Future<Object?> Function(SpiedRequest request)? respond;

  /// A dio that sends through this spy.
  Dio dio() =>
      Dio(BaseOptions(baseUrl: 'http://spy.test'))..httpClientAdapter = this;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final bytes = requestStream == null
        ? <int>[]
        : await requestStream.expand((b) => b).toList();
    final body = bytes.isEmpty ? null : jsonDecode(utf8.decode(bytes));
    final req = SpiedRequest(
      options.method,
      options.path,
      body,
      options.queryParameters,
    );
    requests.add(req);
    final answer = await (respond?.call(req) ?? Future.value(const {}));
    return ResponseBody.fromString(
      jsonEncode(answer),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
