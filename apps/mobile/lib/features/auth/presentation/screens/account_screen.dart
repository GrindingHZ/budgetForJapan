import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/di/providers.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/router/push_once.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/periods.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../domain/entities/me.dart';
import '../../domain/rules/account_rules.dart';
import '../providers/session_controller.dart';
import '../widgets/auth_messages.dart';
import '../widgets/auth_page.dart';
import '../../../../core/widgets/page_parts.dart';

/// Settings → Account: display name (BR-ACC-04), username change once per
/// 30 days (BR-ACC-05), sign out (BR-ACC-07), delete account (BR-ACC-08).
class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = context.colors;
    final s = ref.watch(sessionControllerProvider);
    final me = s.me;
    return switch (s.stage) {
      SessionStage.loading => const Scaffold(
        appBar: AppTopBar(),
        body: Center(child: CircularProgressIndicator()),
      ),
      SessionStage.signedIn when me != null => Scaffold(
        resizeToAvoidBottomInset: false,
        appBar: AppTopBar(title: l.settingsAccount),
        body: _SignedIn(me: me),
      ),
      _ => AuthPage(
        topBar: const AppTopBar(),
        media: const IconCircle.primary(PhosphorIconsRegular.user, size: 56),
        title: l.settingsAccount,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (s.expired) ...[
              Text(
                l.signInExpired,
                style: AppText.body.copyWith(color: c.fgNegative),
              ),
              const SizedBox(height: AppSpace.s8),
            ],
            Text(l.accountSignedOut, key: const Key('account-signed-out')),
          ],
        ),
        bottom: PrimaryButton(
          key: const Key('account-sign-in'),
          label: l.accountSignIn,
          onPressed: () => context.pushOnce(Routes.signIn),
        ),
      ),
    };
  }
}

class _SignedIn extends ConsumerWidget {
  const _SignedIn({required this.me});

  final Me me;

  Future<void> _guard(
    BuildContext context,
    Future<void> Function() action, {
    String? done,
  }) async {
    final l = context.l10n;
    try {
      await action();
      if (done != null && context.mounted) {
        showToast(context, done, icon: PhosphorIconsFill.checkCircle);
      }
    } catch (e) {
      if (context.mounted) showToast(context, authErrorText(l, e), error: true);
    }
  }

  Future<String?> _ask(
    BuildContext context, {
    required String title,
    required String label,
    required String initial,
    String? body,
    String? prefix,
  }) => showAppBottomSheet<String>(
    context: context,
    title: title,
    builder: (_) =>
        _EditSheet(label: label, initial: initial, body: body, prefix: prefix),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final colors = context.colors;
    final c = ref.read(sessionControllerProvider.notifier);
    final now = ref.watch(clockProvider).now();
    final canChange = AccountRules.canChangeUsername(me, now);
    final next = me.usernameChangeAllowedAt;
    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpace.s32),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.gutter,
            AppSpace.s8,
            AppSpace.gutter,
            AppSpace.s8,
          ),
          child: Row(
            children: [
              ProfileAvatar(name: me.displayName),
              const SizedBox(width: AppSpace.s16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      me.displayName,
                      style: AppText.title3.copyWith(color: colors.fg),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (me.email != null)
                      Text(
                        me.email!,
                        style: AppText.label2.copyWith(color: colors.fgMuted),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        SectionHeader(title: l.accountProfileSection),
        ListCell.navigation(
          key: const Key('account-display-name'),
          media: const IconCircle(PhosphorIconsRegular.identificationCard),
          title: l.accountDisplayName,
          description: me.displayName,
          onTap: () async {
            final v = await _ask(
              context,
              title: l.accountDisplayName,
              label: l.accountDisplayName,
              initial: me.displayName,
            );
            if (v == null || !context.mounted) return;
            if (!AccountRules.isValidDisplayName(v)) {
              showToast(context, l.displayNameInvalid, error: true);
              return;
            }
            await _guard(
              context,
              () => c.changeDisplayName(v),
              done: l.accountSaved,
            );
          },
        ),
        ListCell(
          key: const Key('account-username'),
          media: const IconCircle(PhosphorIconsRegular.at),
          title: l.accountUsername,
          description: canChange || next == null
              ? '@${me.username ?? ''}'
              : '@${me.username ?? ''} · '
                    '${l.accountUsernameNextChange(DateFormat.yMMMd().format(Myt.wall(next)))}',
          chevron: canChange,
          onTap: !canChange
              ? null
              : () async {
                  final v = await _ask(
                    context,
                    title: l.accountChangeUsername,
                    label: l.accountUsername,
                    initial: me.username ?? '',
                    body: l.errorUsernameTooSoon,
                    prefix: '@',
                  );
                  if (v == null || !context.mounted) return;
                  if (!AccountRules.isValidUsername(v)) {
                    showToast(context, l.usernameInvalid, error: true);
                    return;
                  }
                  await _guard(
                    context,
                    () => c.changeUsername(v),
                    done: l.accountSaved,
                  );
                },
        ),
        if (me.email != null)
          ListCell(
            media: const IconCircle(PhosphorIconsRegular.envelopeSimple),
            title: l.accountEmail,
            description: me.email,
          ),
        const SizedBox(height: AppSpace.s24),
        // Signing out keeps the phone's data: a plain row, not a red one.
        ListCell(
          key: const Key('account-sign-out'),
          media: const IconCircle(PhosphorIconsRegular.signOut),
          title: l.accountSignOut,
          description: l.accountSignOutBody,
          onTap: () async {
            final ok = await showAppBottomSheet<bool>(
              context: context,
              title: l.accountSignOutTitle,
              builder: (sheet) => _ConfirmSheet(
                body: l.accountSignOutBody,
                confirmKey: const Key('account-sign-out-confirm'),
                confirmLabel: l.accountSignOut,
              ),
            );
            if (ok != true || !context.mounted) return;
            await _guard(context, c.signOut);
          },
        ),
        ListCell.destructive(
          key: const Key('account-delete'),
          media: const IconCircle(PhosphorIconsRegular.trash),
          title: l.accountDelete,
          onTap: () async {
            final typed = await showAppBottomSheet<String>(
              context: context,
              title: l.accountDelete,
              builder: (_) => _DeleteSheet(me: me),
            );
            if (typed == null || !context.mounted) return;
            await _guard(
              context,
              () => c.deleteAccount(typed),
              done: l.accountDeleteStarted,
            );
          },
        ),
      ],
    );
  }
}

/// A sheet body: muted text and one action, with Cancel under it.
class _ConfirmSheet extends StatelessWidget {
  const _ConfirmSheet({
    required this.body,
    required this.confirmKey,
    required this.confirmLabel,
  });

  final String body;
  final Key confirmKey;
  final String confirmLabel;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(body, style: AppText.body.copyWith(color: context.colors.fgMuted)),
        const SizedBox(height: AppSpace.s24),
        PrimaryButton(
          key: confirmKey,
          label: confirmLabel,
          onPressed: () => Navigator.pop(context, true),
        ),
        const SizedBox(height: AppSpace.s4),
        TertiaryButton(
          label: context.l10n.cancel,
          expand: true,
          onPressed: () => Navigator.pop(context),
        ),
      ],
    ),
  );
}

/// One text field and Save, for the display name and the username.
class _EditSheet extends StatefulWidget {
  const _EditSheet({
    required this.label,
    required this.initial,
    this.body,
    this.prefix,
  });

  final String label;
  final String initial;
  final String? body;
  final String? prefix;

  @override
  State<_EditSheet> createState() => _EditSheetState();
}

class _EditSheetState extends State<_EditSheet> {
  late final _c = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.body != null) ...[
          Text(
            widget.body!,
            style: AppText.body.copyWith(color: context.colors.fgMuted),
          ),
          const SizedBox(height: AppSpace.s16),
        ],
        AppTextField(
          key: const Key('account-dialog-field'),
          label: widget.label,
          controller: _c,
          autofocus: true,
          prefix: widget.prefix == null ? null : Text(widget.prefix!),
          onSubmitted: (v) => Navigator.pop(context, v),
        ),
        const SizedBox(height: AppSpace.s24),
        PrimaryButton(
          key: const Key('account-dialog-ok'),
          label: context.l10n.save,
          onPressed: () => Navigator.pop(context, _c.text),
        ),
      ],
    ),
  );
}

/// BR-ACC-08: the button works only once the username is typed.
class _DeleteSheet extends StatefulWidget {
  const _DeleteSheet({required this.me});

  final Me me;

  @override
  State<_DeleteSheet> createState() => _DeleteSheetState();
}

class _DeleteSheetState extends State<_DeleteSheet> {
  final _c = TextEditingController();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final ok = AccountRules.deleteConfirmed(widget.me, _c.text);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l.accountDeleteBody,
            style: AppText.body.copyWith(color: context.colors.fgMuted),
          ),
          const SizedBox(height: AppSpace.s16),
          AppTextField(
            key: const Key('delete-username'),
            label: l.accountUsername,
            controller: _c,
            prefix: const Text('@'),
            hint: widget.me.username,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: AppSpace.s24),
          SecondaryButton(
            key: const Key('delete-confirm'),
            label: l.accountDeleteConfirm,
            destructive: true,
            onPressed: ok ? () => Navigator.pop(context, _c.text) : null,
          ),
          const SizedBox(height: AppSpace.s4),
          TertiaryButton(
            label: l.cancel,
            expand: true,
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }
}
