import 'package:bolui/core/l10n/gen/app_localizations_en.dart';
import 'package:bolui/features/auth/domain/repositories/auth_gateway.dart';
import 'package:bolui/features/auth/presentation/widgets/auth_messages.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final l = AppLocalizationsEn();

  test('a failed sign-in shows the Clerk detail so support can see why', () {
    final text = authErrorText(
      l,
      const AuthException(
        AuthError.failed,
        'sign_up:missing_requirements,missing:username',
      ),
    );
    expect(text, startsWith(l.signInErrorFailed));
    expect(text, contains('sign_up:missing_requirements'));
  });

  test('a failure without detail shows only the message', () {
    expect(
      authErrorText(l, const AuthException(AuthError.failed)),
      l.signInErrorFailed,
    );
  });
}
