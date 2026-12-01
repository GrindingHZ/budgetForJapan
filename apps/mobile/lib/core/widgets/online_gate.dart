import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../di/session.dart';
import '../l10n/l10n.dart';
import '../router/routes.dart';
import '../theme/tokens.dart';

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
    final c = BoLuiColors.of(context);
    return Center(
      key: const Key('social-sign-in'),
      child: Padding(
        padding: const EdgeInsets.all(BoLuiSpace.l),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.people_outline, size: 40, color: c.muted),
            const SizedBox(height: BoLuiSpace.m),
            Text(l.socialSignInTitle, style: BoLuiType.title),
            const SizedBox(height: BoLuiSpace.s),
            Text(
              l.socialSignInBody,
              textAlign: TextAlign.center,
              style: BoLuiType.body.copyWith(color: c.muted),
            ),
            const SizedBox(height: BoLuiSpace.m),
            FilledButton(
              key: const Key('social-sign-in-button'),
              onPressed: () => context.push(Routes.signIn),
              child: Text(l.socialSignInButton),
            ),
          ],
        ),
      ),
    );
  }
}

/// A loading / error / empty frame for social lists.
class SocialErrorView extends StatelessWidget {
  const SocialErrorView({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final c = BoLuiColors.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(BoLuiSpace.l),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: BoLuiType.body.copyWith(color: c.muted),
            ),
            const SizedBox(height: BoLuiSpace.s),
            OutlinedButton(
              key: const Key('social-retry'),
              onPressed: onRetry,
              child: Text(context.l10n.socialRetry),
            ),
          ],
        ),
      ),
    );
  }
}
