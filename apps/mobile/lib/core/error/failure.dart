/// Every error a screen can show. Data code maps exceptions to these.
sealed class Failure implements Exception {
  const Failure(this.message);

  /// A developer message. Screens show their own localized text per type.
  final String message;

  @override
  String toString() => '$runtimeType($message)';
}

/// Local database problems.
final class DatabaseFailure extends Failure {
  const DatabaseFailure(super.message);
}

/// The input breaks a rule (for example an empty amount).
final class ValidationFailure extends Failure {
  const ValidationFailure(super.message);
}

/// A record that is not there (any more).
final class NotFoundFailure extends Failure {
  const NotFoundFailure(super.message);
}

/// The same payment is already saved (BR-CHK-03, TC-CHK-06).
final class DuplicateFailure extends Failure {
  const DuplicateFailure(super.message);
}

/// Network, timeout or server errors (filled in by core/network later).
final class NetworkFailure extends Failure {
  const NetworkFailure(super.message, {this.statusCode, this.code});

  final int? statusCode;
  final String? code;
}

/// An API error response `{error: {code, message, details}}` (TR-API-04).
/// Screens switch on [code] (a value of `ErrorCode` in the contract, or
/// `UNKNOWN`), never on the server message (core/network/api_error.dart).
final class ApiFailure extends Failure {
  const ApiFailure(
    this.code, {
    required this.statusCode,
    String message = '',
    this.details = const {},
  }) : super(message);

  final String code;
  final int statusCode;
  final Map<String, Object?> details;

  @override
  String toString() => 'ApiFailure($statusCode $code)';
}

/// The user must sign in again.
final class AuthFailure extends Failure {
  const AuthFailure(super.message);
}

/// A native call failed.
final class PlatformFailure extends Failure {
  const PlatformFailure(super.message);
}

/// Anything else.
final class UnexpectedFailure extends Failure {
  const UnexpectedFailure(super.message);
}
