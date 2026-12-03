import 'package:dio/dio.dart';

import '../error/failure.dart';

/// The error codes of the contract (schema `ErrorCode`, spec 13.3). The app
/// maps codes, never messages (TR-API-04).
abstract final class ApiErrorCode {
  static const validationFailed = 'VALIDATION_FAILED';
  static const wrongEnvironment = 'WRONG_ENVIRONMENT';
  static const unauthenticated = 'UNAUTHENTICATED';
  static const forbidden = 'FORBIDDEN';
  static const blocked = 'BLOCKED';
  static const consentRequired = 'CONSENT_REQUIRED';
  static const usernameRequired = 'USERNAME_REQUIRED';
  static const notFound = 'NOT_FOUND';
  static const usernameTaken = 'USERNAME_TAKEN';
  static const usernameChangeTooSoon = 'USERNAME_CHANGE_TOO_SOON';
  static const alreadyFriends = 'ALREADY_FRIENDS';
  static const requestExists = 'REQUEST_EXISTS';
  static const friendLimitReached = 'FRIEND_LIMIT_REACHED';
  static const groupFull = 'GROUP_FULL';
  static const groupLimitReached = 'GROUP_LIMIT_REACHED';
  static const alreadyMember = 'ALREADY_MEMBER';
  static const paymentNotSynced = 'PAYMENT_NOT_SYNCED';
  static const idConflict = 'ID_CONFLICT';
  static const requestExpired = 'REQUEST_EXPIRED';
  static const payloadTooLarge = 'PAYLOAD_TOO_LARGE';
  static const upgradeRequired = 'UPGRADE_REQUIRED';
  static const rateLimited = 'RATE_LIMITED';
  static const internal = 'INTERNAL';
  static const upstreamUnavailable = 'UPSTREAM_UNAVAILABLE';

  /// POST /v1/capture/extract: no AI answer; the card keeps its regex reading.
  static const aiUnavailable = 'AI_UNAVAILABLE';

  /// A body without a known code (a proxy page, an old server).
  static const unknown = 'UNKNOWN';

  static const all = <String>{
    validationFailed,
    wrongEnvironment,
    unauthenticated,
    forbidden,
    blocked,
    consentRequired,
    usernameRequired,
    notFound,
    usernameTaken,
    usernameChangeTooSoon,
    alreadyFriends,
    requestExists,
    friendLimitReached,
    groupFull,
    groupLimitReached,
    alreadyMember,
    paymentNotSynced,
    idConflict,
    requestExpired,
    payloadTooLarge,
    upgradeRequired,
    rateLimited,
    internal,
    upstreamUnavailable,
    aiUnavailable,
  };

  /// The code the server would send for [status] when the body has none.
  static String forStatus(int status) => switch (status) {
    400 => validationFailed,
    401 => unauthenticated,
    403 => forbidden,
    404 => notFound,
    413 => payloadTooLarge,
    426 => upgradeRequired,
    429 => rateLimited,
    503 => upstreamUnavailable,
    >= 500 => internal,
    _ => unknown,
  };
}

/// A [DioException] → [Failure]: an HTTP error with a body becomes an
/// [ApiFailure] with the `error.code` of the envelope; no response (offline,
/// timeout, TLS) becomes a [NetworkFailure].
Failure mapDioError(DioException e) {
  final inner = e.error;
  if (inner is Failure) return inner;
  final response = e.response;
  if (response == null && e.type == DioExceptionType.unknown && inner != null) {
    // A bug in the app (an interceptor threw), not the network.
    return UnexpectedFailure(inner.runtimeType.toString());
  }
  if (response == null) {
    return NetworkFailure(switch (e.type) {
      DioExceptionType.connectionTimeout => 'connect timeout',
      DioExceptionType.sendTimeout => 'send timeout',
      DioExceptionType.receiveTimeout => 'receive timeout',
      DioExceptionType.cancel => 'cancelled',
      DioExceptionType.badCertificate => 'bad certificate',
      _ => 'connection error',
    });
  }
  return apiFailureFromResponse(response.statusCode ?? 0, response.data);
}

/// Reads `{error: {code, message, details}}`. A code the app does not know is
/// kept as it is (so a newer server's code still shows in Sync issues).
ApiFailure apiFailureFromResponse(int status, Object? body) {
  String? code;
  var message = '';
  var details = const <String, Object?>{};
  if (body is Map && body['error'] is Map) {
    final err = body['error'] as Map;
    if (err['code'] is String) code = err['code'] as String;
    if (err['message'] is String) message = err['message'] as String;
    if (err['details'] is Map) {
      details = (err['details'] as Map).cast<String, Object?>();
    }
  }
  return ApiFailure(
    code ?? ApiErrorCode.forStatus(status),
    statusCode: status,
    message: message,
    details: details,
  );
}

/// True for errors that a later try may fix: no response, or a 5xx/429.
bool isTransient(Failure f) => switch (f) {
  NetworkFailure() => true,
  ApiFailure(:final statusCode) => statusCode >= 500 || statusCode == 429,
  _ => false,
};

/// Runs one API call and turns a [DioException] into its [Failure].
Future<T> guardApi<T>(Future<T> Function() call) async {
  try {
    return await call();
  } on DioException catch (e) {
    throw mapDioError(e);
  }
}
