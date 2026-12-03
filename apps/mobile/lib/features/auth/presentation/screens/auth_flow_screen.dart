import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/router/push_once.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../domain/entities/me.dart';
import '../../domain/rules/account_rules.dart';
import '../providers/session_controller.dart';
import '../widgets/auth_messages.dart';
import '../widgets/auth_page.dart';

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
    return switch (s.stage) {
      SessionStage.loading => const Scaffold(
        appBar: AppTopBar(nav: TopBarNav.close),
        body: Center(child: CircularProgressIndicator()),
      ),
      SessionStage.signedOut => SignInView(expired: s.expired),
      SessionStage.differentAccount => const DifferentAccountView(),
      SessionStage.consent => ConsentView(me: s.me),
      SessionStage.profile => ProfileView(me: s.me),
      SessionStage.signedIn => Scaffold(
        appBar: const AppTopBar(nav: TopBarNav.close),
        body: Center(child: Text(context.l10n.signedInDone)),
      ),
    };
  }
}

/// Runs [action] with a busy flag. Its error goes to [onError], or to a toast.
mixin _Busy<T extends StatefulWidget> on State<T> {
  bool busy = false;

  Future<bool> run(
    Future<void> Function() action, {
    ValueChanged<String>? onError,
  }) async {
    if (busy) return false;
    setState(() => busy = true);
    try {
      await action();
      return true;
    } catch (e) {
      if (mounted) {
        final text = authErrorText(context.l10n, e);
        if (onError != null) {
          onError(text);
        } else {
          showToast(context, text, error: true);
        }
      }
      return false;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
}

/// BR-ACC-02: email, then the one-time code.
class SignInView extends ConsumerStatefulWidget {
  const SignInView({super.key, this.expired = false});

  final bool expired;

  @override
  ConsumerState<SignInView> createState() => _SignInViewState();
}

class _SignInViewState extends ConsumerState<SignInView> with _Busy {
  static final _emailShape = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  final _email = TextEditingController();
  final _code = TextEditingController();
  String? _codeSentTo;
  String? _emailError;
  String? _codeError;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    super.dispose();
  }

  SessionController get _c => ref.read(sessionControllerProvider.notifier);

  bool get _emailOk => _emailShape.hasMatch(_email.text.trim());

  Future<void> _sendCode() async {
    if (!_emailOk) return;
    final email = _email.text.trim();
    final ok = await run(
      () => _c.sendEmailCode(email),
      onError: (e) => setState(() => _emailError = e),
    );
    if (ok && mounted) {
      _code.clear();
      setState(() {
        _codeSentTo = email;
        _codeError = null;
      });
    }
  }

  Future<void> _resend() async {
    final email = _codeSentTo;
    if (email == null) return;
    final ok = await run(() => _c.sendEmailCode(email));
    if (ok && mounted) showToast(context, context.l10n.signInCodeResent);
  }

  Future<void> _verify(String code) => run(
    () => _c.verifyEmailCode(code),
    onError: (e) => setState(() => _codeError = e),
  );

  void _back() => setState(() {
    _codeSentTo = null;
    _codeError = null;
  });

  @override
  Widget build(BuildContext context) {
    final configured = ref.watch(authConfiguredProvider);
    return _codeSentTo == null || !configured
        ? _emailPage(context, configured)
        : _codePage(context, _codeSentTo!);
  }

  Widget _emailPage(BuildContext context, bool configured) {
    final l = context.l10n;
    final c = context.colors;
    return AuthPage(
      topBar: AppTopBar(
        nav: TopBarNav.none,
        leading: const BoLuiMark(size: 28),
        action: IconButton(
          icon: const Icon(PhosphorIconsRegular.x),
          tooltip: l.close,
          onPressed: () => Navigator.maybePop(context),
        ),
      ),
      title: l.signInHeading,
      body: Text(l.signInIntro),
      content: [
        if (widget.expired)
          Gutter(
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpace.s24),
              child: _Notice(
                key: const Key('sign-in-expired'),
                text: l.signInExpired,
                color: c.fgNegative,
              ),
            ),
          ),
        if (!configured)
          Gutter(
            _Notice(
              key: const Key('clerk-missing'),
              text: l.signInClerkMissing,
              color: c.fgMuted,
              icon: PhosphorIconsRegular.info,
            ),
          )
        else
          Gutter(
            AppTextField(
              key: const Key('sign-in-email'),
              label: l.signInEmailLabel,
              hint: l.signInEmailHint,
              controller: _email,
              autofocus: !widget.expired,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              textInputAction: TextInputAction.send,
              error: _emailError,
              onChanged: (_) => setState(() => _emailError = null),
              onSubmitted: (_) => _sendCode(),
            ),
          ),
      ],
      bottom: !configured
          ? null
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PrimaryButton(
                  key: const Key('sign-in-send-code'),
                  label: l.signInSendCode,
                  loading: busy,
                  onPressed: _emailOk ? _sendCode : null,
                ),
                const SizedBox(height: AppSpace.s16),
                HighlightText(
                  key: const Key('sign-in-legal'),
                  text: l.signInLegal(l.settingsPrivacy),
                  part: l.settingsPrivacy,
                  style: AppText.legal.copyWith(color: c.fgMuted),
                  onTap: () => context.pushOnce(Routes.privacy),
                ),
              ],
            ),
    );
  }

  Widget _codePage(BuildContext context, String email) {
    final l = context.l10n;
    final c = context.colors;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: AuthPage(
        topBar: AppTopBar(nav: TopBarNav.back, onNav: _back),
        title: l.signInVerifyTitle,
        body: HighlightText(
          key: const Key('sign-in-code-sent'),
          text: l.signInCodeSent(email),
          part: email,
        ),
        content: [
          Gutter(
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l.signInCodeLabel,
                  style: AppText.label1.copyWith(color: c.fg),
                ),
                const SizedBox(height: AppSpace.s8),
                CodeInput(
                  key: const Key('sign-in-code'),
                  controller: _code,
                  enabled: !busy,
                  error: _codeError,
                  onChanged: (_) {
                    if (_codeError != null) setState(() => _codeError = null);
                  },
                  onCompleted: _verify,
                ),
                SizedBox(
                  height: AppSpace.s48,
                  child: busy
                      ? const Center(
                          child: SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(strokeWidth: 2.5),
                          ),
                        )
                      : null,
                ),
                ResendCodePill(
                  key: const Key('sign-in-resend'),
                  onResend: _resend,
                ),
                const SizedBox(height: AppSpace.s8),
                Center(
                  child: TertiaryButton(
                    key: const Key('sign-in-go-back'),
                    label: l.signInGoBack,
                    onPressed: _back,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A one-line notice with an icon, in [color].
class _Notice extends StatelessWidget {
  const _Notice({
    super.key,
    required this.text,
    required this.color,
    this.icon = PhosphorIconsRegular.warningCircle,
  });

  final String text;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Icon(icon, size: AppSize.iconS + 2, color: color),
      ),
      const SizedBox(width: AppSpace.s8),
      Expanded(
        child: Text(text, style: AppText.label2.copyWith(color: color)),
      ),
    ],
  );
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
  /// Nothing is picked at first: neither choice is the default.
  bool? _keep;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = ref.read(sessionControllerProvider.notifier);
    final keep = _keep;
    return AuthPage(
      media: const IconCircle.primary(PhosphorIconsRegular.devices, size: 56),
      title: l.diffAccountTitle,
      body: Text(l.diffAccountBody),
      content: [
        Gutter(
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Choice(
                key: const Key('diff-account-remove'),
                icon: PhosphorIconsRegular.trash,
                title: l.diffAccountRemove,
                body: l.diffAccountRemoveBody,
                selected: keep == false,
                onTap: busy ? null : () => setState(() => _keep = false),
              ),
              const SizedBox(height: AppSpace.s12),
              _Choice(
                key: const Key('diff-account-keep'),
                icon: PhosphorIconsRegular.arrowsMerge,
                title: l.diffAccountKeep,
                body: l.diffAccountKeepBody,
                selected: keep == true,
                onTap: busy ? null : () => setState(() => _keep = true),
              ),
            ],
          ),
        ),
      ],
      bottom: PrimaryButton(
        key: const Key('diff-account-continue'),
        label: l.profileContinue,
        loading: busy,
        onPressed: keep == null
            ? null
            : () => run(keep ? c.keepAndMerge : c.removePhoneData),
      ),
    );
  }
}

/// One of two equal options: icon, title, full explanation, radio mark.
class _Choice extends StatelessWidget {
  const _Choice({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String body;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.card),
      side: BorderSide(
        color: selected ? c.linePrimary : c.line,
        width: selected ? AppSize.focusBorderWidth : AppSize.borderWidth,
      ),
    );
    return Semantics(
      selected: selected,
      inMutuallyExclusiveGroup: true,
      button: true,
      child: Material(
        color: c.bg,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppSpace.s16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconCircle(icon),
                const SizedBox(width: AppSpace.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: AppText.headline.copyWith(color: c.fg),
                      ),
                      const SizedBox(height: AppSpace.s2),
                      Text(
                        body,
                        style: AppText.label2.copyWith(color: c.fgMuted),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpace.s8),
                Icon(
                  selected
                      ? PhosphorIconsFill.radioButton
                      : PhosphorIconsRegular.circle,
                  color: selected ? c.fgPrimary : c.fgMuted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// BR-PRV-01: what is uploaded; an explicit I agree before the first sync.
class ConsentView extends ConsumerStatefulWidget {
  const ConsentView({super.key, this.me});

  /// Says whether the username step follows.
  final Me? me;

  @override
  ConsumerState<ConsentView> createState() => _ConsentViewState();
}

class _ConsentViewState extends ConsumerState<ConsentView> with _Busy {
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final colors = context.colors;
    final c = ref.read(sessionControllerProvider.notifier);
    // Not a ListCell: these lines must never be cut short.
    Widget item(IconData icon, String text) => Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.gutter,
        vertical: AppSpace.s8,
      ),
      child: Row(
        children: [
          IconCircle(icon),
          const SizedBox(width: AppSpace.s12),
          Expanded(
            child: Text(text, style: AppText.body.copyWith(color: colors.fg)),
          ),
        ],
      ),
    );
    return AuthPage(
      title: l.consentSetupTitle,
      body: MetaLine(text: l.uiApproxMinutes(1)),
      content: [
        Gutter(
          AppStepper(
            steps: [
              AppStep(title: l.consentStepEmail, state: AppStepState.done),
              AppStep(
                title: l.consentStepAgree,
                description: l.consentStepAgreeBody,
                state: AppStepState.current,
              ),
              if (widget.me?.needsUsername ?? true)
                AppStep(title: l.consentStepProfile, state: AppStepState.todo),
            ],
          ),
        ),
        SectionHeader(title: l.consentTitle),
        Gutter(
          Text(
            l.consentIntro,
            style: AppText.body.copyWith(color: colors.fgMuted),
          ),
        ),
        const SizedBox(height: AppSpace.s8),
        item(PhosphorIconsRegular.receipt, l.consentPayments),
        item(PhosphorIconsRegular.squaresFour, l.consentCategories),
        item(PhosphorIconsRegular.slidersHorizontal, l.consentSettings),
        SectionHeader(title: l.privacyStaysTitle),
        Gutter(
          Text(
            l.consentStays,
            style: AppText.body.copyWith(color: colors.fgMuted),
          ),
        ),
        const SizedBox(height: AppSpace.s16),
        Gutter(
          Text(
            l.consentPrivacy,
            style: AppText.legal.copyWith(color: colors.fgMuted),
          ),
        ),
      ],
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PrimaryButton(
            key: const Key('consent-agree'),
            label: l.consentAgree,
            loading: busy,
            onPressed: () => run(c.agreeToUpload),
          ),
          const SizedBox(height: AppSpace.s4),
          TertiaryButton(
            key: const Key('consent-decline'),
            label: l.consentDecline,
            expand: true,
            onPressed: busy ? null : () => run(c.declineUpload),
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
      !_checking &&
      _availability == UsernameAvailability.available &&
      AccountRules.isValidDisplayName(_name.text);

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    final (String? help, String? error) = _checking
        ? (l.usernameChecking, null)
        : switch (_availability) {
            UsernameAvailability.available => (l.usernameAvailable, null),
            UsernameAvailability.taken => (null, l.usernameTaken),
            UsernameAvailability.invalid => (null, l.usernameInvalid),
            null => (l.profileUsernameHelp, null),
          };
    final Widget? status = _checking
        ? const SizedBox.square(
            dimension: AppSize.iconS + 2,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : _availability == UsernameAvailability.available
        ? Icon(PhosphorIconsFill.checkCircle, color: c.fgPositive)
        : null;
    return AuthPage(
      title: l.consentSetupTitle,
      body: MetaLine(text: l.uiApproxMinutes(1)),
      content: [
        Gutter(
          AppStepper(
            steps: [
              AppStep(title: l.consentStepEmail, state: AppStepState.done),
              AppStep(title: l.consentStepAgree, state: AppStepState.done),
              AppStep(
                title: l.profileTitle,
                description: l.profileDisplayNameHelp,
                state: AppStepState.current,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.s24),
        Gutter(
          AppTextField(
            key: const Key('profile-username'),
            label: l.profileUsernameLabel,
            controller: _username,
            prefix: const Text('@'),
            suffix: status,
            helper: help,
            helperPositive:
                !_checking && _availability == UsernameAvailability.available,
            error: error,
            autofillHints: const [AutofillHints.username],
            textInputAction: TextInputAction.next,
            onChanged: (_) => _scheduleCheck(),
          ),
        ),
        const SizedBox(height: AppSpace.s24),
        Gutter(
          AppTextField(
            key: const Key('profile-display-name'),
            label: l.profileDisplayNameLabel,
            controller: _name,
            autofillHints: const [AutofillHints.name],
            inputFormatters: [LengthLimitingTextInputFormatter(40)],
            error: AccountRules.isValidDisplayName(_name.text)
                ? null
                : l.displayNameInvalid,
            onChanged: (_) => setState(() {}),
          ),
        ),
      ],
      bottom: PrimaryButton(
        key: const Key('profile-continue'),
        label: l.profileContinue,
        loading: busy,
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
      ),
    );
  }
}
