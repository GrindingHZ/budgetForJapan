import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../di/session.dart';
import '../error/failure.dart';
import '../l10n/l10n.dart';
import '../router/push_once.dart';
import '../router/routes.dart';
import '../theme/tokens.dart';
import 'ui/ui.dart';

/// BR-ACC-01: friends, groups and posts need an account with consent. Shows
/// [child] when online features run, else a sign-in prompt.
class OnlineGate extends ConsumerWidget {
  const OnlineGate({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(onlineFeaturesEnabledProvider)) return child;
    return const SignInPrompt();
  }
}

class SignInPrompt extends StatelessWidget {
  const SignInPrompt({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return _CenteredState(
      key: const Key('social-sign-in'),
      illustration: BoLuiIllustration.friends,
      title: l.socialSignInTitle,
      body: l.socialSignInBody,
      action: PrimaryButton(
        key: const Key('social-sign-in-button'),
        label: l.socialSignInButton,
        expand: false,
        onPressed: () => context.pushOnce(Routes.signIn),
      ),
    );
  }
}

/// The error frame of a social list: what went wrong and Try again, with
/// [message] as the muted body. Pass the [error] to show the offline picture
/// and title when there is no connection.
class SocialErrorView extends StatelessWidget {
  const SocialErrorView({
    super.key,
    this.title,
    required this.message,
    required this.onRetry,
    this.error,
    this.illustration,
  });

  final String? title;
  final String message;
  final VoidCallback onRetry;
  final Object? error;

  /// Replaces the error or offline picture (e.g. a group that is gone).
  final BoLuiIllustration? illustration;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final offline = error is NetworkFailure;
    return _CenteredState(
      illustration:
          illustration ??
          (offline ? BoLuiIllustration.offline : BoLuiIllustration.error),
      title: title ?? (offline ? l.stateOfflineTitle : l.stateErrorTitle),
      body: message,
      action: SecondaryButton(
        key: const Key('social-retry'),
        label: context.l10n.socialRetry,
        expand: false,
        compact: true,
        onPressed: onRetry,
      ),
    );
  }
}

/// [EmptyState] anatomy with a caller-keyed action button.
class _CenteredState extends StatelessWidget {
  const _CenteredState({
    super.key,
    required this.illustration,
    required this.title,
    this.body,
    required this.action,
  });

  final BoLuiIllustration illustration;
  final String title;
  final String? body;
  final Widget action;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.s32,
          vertical: AppSpace.s40,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Illustration(illustration, size: 160),
            const SizedBox(height: AppSpace.s24),
            Text(
              title,
              textAlign: TextAlign.center,
              style: AppText.title2.copyWith(color: c.fg),
            ),
            if (body != null) ...[
              const SizedBox(height: AppSpace.s8),
              Text(
                body!,
                textAlign: TextAlign.center,
                style: AppText.body.copyWith(color: c.fgMuted),
              ),
            ],
            const SizedBox(height: AppSpace.s24),
            action,
          ],
        ),
      ),
    );
  }
}
