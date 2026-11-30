import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// One request the spy saw.
class ApiCall {
  ApiCall(this.options, this.bytes);

  final RequestOptions options;
  final List<int> bytes;

  String get method => options.method;
  String get path => options.uri.path;
  Map<String, String> get query => options.uri.queryParameters;
  Map<String, Object?> get headers => options.headers;
  String get rawBody => utf8.decode(bytes, allowMalformed: true);

  Object? get json => bytes.isEmpty ? null : jsonDecode(utf8.decode(bytes));

  @override
  String toString() => '$method ${options.uri}';
}

/// An answer: status and JSON body (or a raw string).
class ApiAnswer {
  const ApiAnswer(this.status, [this.body]);

  const ApiAnswer.ok([Object? body]) : this(200, body);

  /// The error envelope of the contract `{error: {code, message, details}}`.
  ApiAnswer.error(int status, String code, {Map<String, Object?>? details})
    : this(status, {
        'error': {
          'code': code,
          'message': 'server text the app must not show',
          'details': details ?? const {},
        },
      });

  final int status;
  final Object? body;
}

/// An HTTP spy for dio with status codes and query parameters (the social
/// remotes map error codes, so they need non-200 answers).
class ApiSpy implements HttpClientAdapter {
  ApiSpy([this.respond]);

  final calls = <ApiCall>[];

  /// Null or a null answer → 200 `{}`.
  ApiAnswer? Function(ApiCall call)? respond;

  Dio dio({String baseUrl = 'http://api.test'}) =>
      Dio(BaseOptions(baseUrl: baseUrl))..httpClientAdapter = this;

  ApiCall get last => calls.last;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final bytes = requestStream == null
        ? <int>[]
        : await requestStream.expand((b) => b).toList();
    final call = ApiCall(options, bytes);
    calls.add(call);
    final a = respond?.call(call) ?? const ApiAnswer.ok({});
    final body = a.body;
    return ResponseBody.fromString(
      body == null ? '' : (body is String ? body : jsonEncode(body)),
      a.status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
