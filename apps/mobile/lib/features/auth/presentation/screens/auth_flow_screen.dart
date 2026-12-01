import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/tokens.dart';
import '../../domain/entities/auth_session.dart';
import '../../domain/entities/me.dart';
import '../../domain/repositories/auth_gateway.dart';
import '../../domain/rules/account_rules.dart';
import '../providers/session_controller.dart';
import '../widgets/auth_messages.dart';
import 'oauth_web_view.dart';

/// The account flow on one route (/sign-in): sign in → "Remove this phone's
/// data first?" (BR-ACC-07) → upload notice (BR-PRV-01) → username and
/// display name (BR-ACC-03/04) → back where the user came from.
class AuthFlowScreen extends ConsumerWidget {
  const AuthFlowScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(sessionControllerProvider.select((s) => s.stage), (prev, next) {
      if (next == SessionStage.signedIn && prev != SessionStage.signedIn) {
        if (context.canPop()) {
          context.pop();
        } else {
          context.go(Routes.me);
        }
      }
    });
    final s = ref.watch(sessionControllerProvider);
    final l = context.l10n;
    final (title, body) = switch (s.stage) {
      SessionStage.loading => (
        l.signInTitle,
        const Center(child: CircularProgressIndicator()) as Widget,
      ),
      SessionStage.signedOut => (l.signInTitle, SignInView(expired: s.expired)),
      SessionStage.differentAccount => (
        l.diffAccountTitle,
        const DifferentAccountView(),
      ),
      SessionStage.consent => (l.consentTitle, const ConsentView()),
      SessionStage.profile => (l.profileTitle, ProfileView(me: s.me)),
      SessionStage.signedIn => (
        l.signInTitle,
        Center(child: Text(l.signedInDone)),
      ),
    };
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(child: body),
    );
  }
}

/// Runs [action] with a busy flag and shows its error as a snack bar.
mixin _Busy<T extends StatefulWidget> on State<T> {
  bool busy = false;

  Future<bool> run(Future<void> Function() action) async {
    if (busy) return false;
    setState(() => busy = true);
    try {
      await action();
      return true;
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(content: Text(authErrorText(context.l10n, e))),
          );
      }
      return false;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
}

/// BR-ACC-02: Google, email + one-time code; TR-AUT-02: the dev list.
class SignInView extends ConsumerStatefulWidget {
  const SignInView({super.key, this.expired = false});

  final bool expired;

  @override
  ConsumerState<SignInView> createState() => _SignInViewState();
}

class _SignInViewState extends ConsumerState<SignInView> with _Busy {
  final _email = TextEditingController();
  final _code = TextEditingController();
  String? _codeSentTo;
  Future<List<DevUser>>? _devUsers;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    super.dispose();
  }

  SessionController get _c => ref.read(sessionControllerProvider.notifier);

  Future<void> _google() => run(() async {
    final req = await _c.beginGoogleSignIn();
    if (!mounted) return;
    final redirect = await OAuthWebView.open(context, req);
    if (redirect == null) throw const AuthException(AuthError.cancelled);
    await _c.completeGoogleSignIn(redirect);
  });

  Future<void> _sendCode() async {
    final email = _email.text.trim();
    if (!email.contains('@')) return;
    final ok = await run(() => _c.sendEmailCode(email));
    if (ok && mounted) setState(() => _codeSentTo = email);
  }

  Future<void> _verify() => run(() => _c.verifyEmailCode(_code.text));

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final options = ref.watch(authOptionsProvider);
    final clerk =
        options.contains(SignInOption.google) ||
        options.contains(SignInOption.emailCode);
    final dev = options.contains(SignInOption.devUser);
    if (dev) _devUsers ??= _c.devUsers();
    return ListView(
      padding: const EdgeInsets.all(BoLuiSpace.m),
      children: [
        if (widget.expired)
          Padding(
            padding: const EdgeInsets.only(bottom: BoLuiSpace.m),
            child: Text(
              l.signInExpired,
              key: const Key('sign-in-expired'),
              style: TextStyle(color: BoLuiColors.of(context).danger),
            ),
          ),
        Text(l.signInIntro),
        const SizedBox(height: BoLuiSpace.l),
        if (!clerk)
          Text(l.signInClerkMissing, key: const Key('clerk-missing'))
        else ...[
          if (options.contains(SignInOption.google))
            OutlinedButton.icon(
              key: const Key('sign-in-google'),
              onPressed: busy ? null : _google,
              icon: const Icon(Icons.account_circle_outlined),
              label: Text(l.signInGoogle),
            ),
          const SizedBox(height: BoLuiSpace.m),
          Center(child: Text(l.signInOr)),
          const SizedBox(height: BoLuiSpace.m),
          TextField(
            key: const Key('sign-in-email'),
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            decoration: InputDecoration(labelText: l.signInEmailLabel),
          ),
          const SizedBox(height: BoLuiSpace.s),
          if (_codeSentTo == null)
            FilledButton(
              key: const Key('sign-in-send-code'),
              onPressed: busy ? null : _sendCode,
              child: Text(l.signInSendCode),
            )
          else ...[
            Text(l.signInCodeSent(_codeSentTo!)),
            TextField(
              key: const Key('sign-in-code'),
              controller: _code,
              keyboardType: TextInputType.number,
              autofillHints: const [AutofillHints.oneTimeCode],
              decoration: InputDecoration(labelText: l.signInCodeLabel),
            ),
            const SizedBox(height: BoLuiSpace.s),
            FilledButton(
              key: const Key('sign-in-verify'),
              onPressed: busy ? null : _verify,
              child: Text(l.signInVerify),
            ),
          ],
        ],
        if (dev)
          FutureBuilder<List<DevUser>>(
            future: _devUsers,
            builder: (context, snap) {
              final error = snap.error;
              // The server runs AUTH_MODE=clerk: the dev route does not exist,
              // so the section is hidden instead of showing an error.
              if (error is ApiFailure && error.statusCode == 404) {
                return const SizedBox.shrink();
              }
              final Widget body;
              final users = snap.data;
              if (error != null) {
                body = Padding(
                  padding: const EdgeInsets.all(BoLuiSpace.s),
                  child: Text(authErrorText(l, error)),
                );
              } else if (users == null) {
                body = const Padding(
                  padding: EdgeInsets.all(BoLuiSpace.m),
                  child: Center(child: CircularProgressIndicator()),
                );
              } else if (users.isEmpty) {
                body = Text(l.signInDevEmpty);
              } else {
                body = Column(
                  children: [
                    for (final u in users)
                      ListTile(
                        key: Key('dev-user-${u.username}'),
                        leading: const Icon(Icons.person_outline),
                        title: Text(u.displayName),
                        subtitle: Text('@${u.username}'),
                        enabled: !busy,
                        onTap: () => run(() => _c.signInAsDevUser(u.username)),
                      ),
                  ],
                );
              }
              return Column(
                key: const Key('dev-sign-in-section'),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: BoLuiSpace.l),
                  const Divider(),
                  Text(l.signInDevTitle, style: BoLuiType.title),
                  Text(l.signInDevBody, style: BoLuiType.caption),
                  body,
                ],
              );
            },
          ),
      ],
    );
  }
}

/// BR-ACC-07: Remove / Keep and merge.
class DifferentAccountView extends ConsumerStatefulWidget {
  const DifferentAccountView({super.key});

  @override
  ConsumerState<DifferentAccountView> createState() =>
      _DifferentAccountViewState();
}

class _DifferentAccountViewState extends ConsumerState<DifferentAccountView>
    with _Busy {
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = ref.read(sessionControllerProvider.notifier);
    return Padding(
      padding: const EdgeInsets.all(BoLuiSpace.m),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l.diffAccountBody),
          const Spacer(),
          OutlinedButton(
            key: const Key('diff-account-remove'),
            style: OutlinedButton.styleFrom(
              foregroundColor: BoLuiColors.of(context).danger,
            ),
            onPressed: busy ? null : () => run(c.removePhoneData),
            child: Text(l.diffAccountRemove),
          ),
          const SizedBox(height: BoLuiSpace.s),
          FilledButton(
            key: const Key('diff-account-keep'),
            onPressed: busy ? null : () => run(c.keepAndMerge),
            child: Text(l.diffAccountKeep),
          ),
        ],
      ),
    );
  }
}

/// BR-PRV-01: what is uploaded; an explicit I agree before the first sync.
class ConsentView extends ConsumerStatefulWidget {
  const ConsentView({super.key});

  @override
  ConsumerState<ConsentView> createState() => _ConsentViewState();
}

class _ConsentViewState extends ConsumerState<ConsentView> with _Busy {
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = ref.read(sessionControllerProvider.notifier);
    Widget item(IconData icon, String text) => ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon),
      title: Text(text),
    );
    return Padding(
      padding: const EdgeInsets.all(BoLuiSpace.m),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ListView(
              children: [
                Text(l.consentIntro),
                item(Icons.receipt_long_outlined, l.consentPayments),
                item(Icons.category_outlined, l.consentCategories),
                item(Icons.tune, l.consentSettings),
                const SizedBox(height: BoLuiSpace.s),
                Text(l.consentStays),
                const SizedBox(height: BoLuiSpace.s),
                Text(l.consentPrivacy),
              ],
            ),
          ),
          OutlinedButton(
            key: const Key('consent-decline'),
            onPressed: busy ? null : () => run(c.declineUpload),
            child: Text(l.consentDecline),
          ),
          const SizedBox(height: BoLuiSpace.s),
          FilledButton(
            key: const Key('consent-agree'),
            onPressed: busy ? null : () => run(c.agreeToUpload),
            child: Text(l.consentAgree),
          ),
        ],
      ),
    );
  }
}

/// BR-ACC-03 (username, live check) and BR-ACC-04 (display name).
class ProfileView extends ConsumerStatefulWidget {
  const ProfileView({super.key, this.me, this.debounce});

  final Me? me;

  /// The wait before the live check (tests pass zero).
  final Duration? debounce;

  @override
  ConsumerState<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends ConsumerState<ProfileView> with _Busy {
  late final TextEditingController _username;
  late final TextEditingController _name;
  Timer? _timer;
  UsernameAvailability? _availability;
  bool _checking = false;
  int _check = 0;

  @override
  void initState() {
    super.initState();
    final c = ref.read(sessionControllerProvider.notifier);
    final name = c.defaultDisplayName();
    _name = TextEditingController(text: name);
    _username = TextEditingController(text: AccountRules.suggestUsername(name));
    if (_username.text.isNotEmpty) _scheduleCheck();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _username.dispose();
    _name.dispose();
    super.dispose();
  }

  void _scheduleCheck() {
    _timer?.cancel();
    final value = _username.text;
    if (!AccountRules.isValidUsername(value)) {
      setState(() {
        _availability = value.isEmpty ? null : UsernameAvailability.invalid;
        _checking = false;
      });
      return;
    }
    setState(() => _checking = true);
    _timer = Timer(
      widget.debounce ?? const Duration(milliseconds: 400),
      () => _runCheck(value),
    );
  }

  Future<void> _runCheck(String value) async {
    final n = ++_check;
    UsernameAvailability? a;
    try {
      a = await ref
          .read(sessionControllerProvider.notifier)
          .checkUsername(value);
    } catch (_) {
      a = null;
    }
    if (!mounted || n != _check) return;
    setState(() {
      _availability = a;
      _checking = false;
    });
  }

  bool get _canSubmit =>
      !busy &&
      !_checking &&
      _availability == UsernameAvailability.available &&
      AccountRules.isValidDisplayName(_name.text);

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = BoLuiColors.of(context);
    final (String help, Color color) = _checking
        ? (l.usernameChecking, c.muted)
        : switch (_availability) {
            UsernameAvailability.available => (l.usernameAvailable, c.received),
            UsernameAvailability.taken => (l.usernameTaken, c.danger),
            UsernameAvailability.invalid => (l.usernameInvalid, c.danger),
            null => (l.profileUsernameHelp, c.muted),
          };
    return ListView(
      padding: const EdgeInsets.all(BoLuiSpace.m),
      children: [
        TextField(
          key: const Key('profile-username'),
          controller: _username,
          autocorrect: false,
          decoration: InputDecoration(
            labelText: l.profileUsernameLabel,
            prefixText: '@',
            helperText: help,
            helperStyle: TextStyle(color: color),
          ),
          onChanged: (_) => _scheduleCheck(),
        ),
        const SizedBox(height: BoLuiSpace.m),
        TextField(
          key: const Key('profile-display-name'),
          controller: _name,
          maxLength: 40,
          decoration: InputDecoration(
            labelText: l.profileDisplayNameLabel,
            helperText: l.profileDisplayNameHelp,
            errorText: AccountRules.isValidDisplayName(_name.text)
                ? null
                : l.displayNameInvalid,
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: BoLuiSpace.l),
        FilledButton(
          key: const Key('profile-continue'),
          onPressed: _canSubmit
              ? () => run(
                  () => ref
                      .read(sessionControllerProvider.notifier)
                      .submitProfile(
                        username: _username.text,
                        displayName: _name.text,
                      ),
                )
              : null,
          child: Text(l.profileContinue),
        ),
      ],
    );
  }
}
