import '../../../../core/error/failure.dart';
import '../../../../core/l10n/l10n.dart';
import '../../domain/repositories/auth_gateway.dart';

/// The text for an error of the account flow. Codes, never server messages
/// (TR-API-04).
String authErrorText(AppLocalizations l, Object e) => switch (e) {
  AuthException(error: AuthError.notConfigured) => l.signInClerkMissing,
  AuthException(error: AuthError.codeInvalid) => l.signInErrorCode,
  AuthException(error: AuthError.network) => l.errorNetwork,
  AuthException(error: AuthError.cancelled) => l.signInCancelled,
  // The Clerk detail tells support why a sign-in failed.
  AuthException(error: AuthError.failed, :final detail)
      when detail.isNotEmpty =>
    '${l.signInErrorFailed} ($detail)',
  AuthException() => l.signInErrorFailed,
  ApiFailure(code: 'USERNAME_TAKEN') => l.usernameTaken,
  ApiFailure(code: 'USERNAME_CHANGE_TOO_SOON') => l.errorUsernameTooSoon,
  ApiFailure(code: 'VALIDATION_FAILED') => l.errorValidation,
  ApiFailure(code: 'UPGRADE_REQUIRED') => l.updateRequiredBanner,
  ApiFailure(code: 'WRONG_ENVIRONMENT') => l.errorWrongEnvironment,
  ApiFailure(code: 'UNAUTHENTICATED') => l.signInErrorFailed,
  ApiFailure() => l.errorGeneric,
  ValidationFailure(message: 'USERNAME_CHANGE_TOO_SOON') =>
    l.errorUsernameTooSoon,
  NetworkFailure() => l.errorNetwork,
  _ => l.errorGeneric,
};
