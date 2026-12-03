import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/di/providers.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/router/push_once.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/periods.dart';
import '../../domain/entities/me.dart';
import '../../domain/rules/account_rules.dart';
import '../providers/session_controller.dart';
import '../widgets/auth_messages.dart';

/// Settings → Account: display name (BR-ACC-04), username change once per
/// 30 days (BR-ACC-05), sign out (BR-ACC-07), delete account (BR-ACC-08).
class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final s = ref.watch(sessionControllerProvider);
    final me = s.me;
    return Scaffold(
      appBar: AppBar(title: Text(l.settingsAccount)),
      body: switch (s.stage) {
        SessionStage.loading => const Center(
          child: CircularProgressIndicator(),
        ),
        SessionStage.signedIn when me != null => _SignedIn(me: me),
        _ => Padding(
          padding: const EdgeInsets.all(BoLuiSpace.m),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (s.expired)
                Text(
                  l.signInExpired,
                  style: TextStyle(color: BoLuiColors.of(context).danger),
                ),
              Text(l.accountSignedOut, key: const Key('account-signed-out')),
              const SizedBox(height: BoLuiSpace.m),
              FilledButton(
                key: const Key('account-sign-in'),
                onPressed: () => context.pushOnce(Routes.signIn),
                child: Text(l.accountSignIn),
              ),
            ],
          ),
        ),
      },
    );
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
    final messenger = ScaffoldMessenger.of(context);
    final l = context.l10n;
    try {
      await action();
      if (done != null) {
        messenger.showSnackBar(SnackBar(content: Text(done)));
      }
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(authErrorText(l, e))));
    }
  }

  Future<String?> _ask(
    BuildContext context, {
    required String title,
    required String initial,
    String? body,
    String? prefix,
  }) {
    final controller = TextEditingController(text: initial);
    final l = context.l10n;
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (body != null) Text(body),
            TextField(
              key: const Key('account-dialog-field'),
              controller: controller,
              autofocus: true,
              decoration: InputDecoration(prefixText: prefix),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l.cancel),
          ),
          FilledButton(
            key: const Key('account-dialog-ok'),
            onPressed: () => Navigator.pop(context, controller.text),
            child: Text(l.save),
          ),
        ],
      ),
    ).whenComplete(controller.dispose);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = ref.read(sessionControllerProvider.notifier);
    final now = ref.watch(clockProvider).now();
    final canChange = AccountRules.canChangeUsername(me, now);
    final next = me.usernameChangeAllowedAt;
    return ListView(
      children: [
        ListTile(
          key: const Key('account-display-name'),
          title: Text(l.accountDisplayName),
          subtitle: Text(me.displayName),
          trailing: const Icon(Icons.edit_outlined),
          onTap: () async {
            final v = await _ask(
              context,
              title: l.accountDisplayName,
              initial: me.displayName,
            );
            if (v == null || !context.mounted) return;
            if (!AccountRules.isValidDisplayName(v)) {
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text(l.displayNameInvalid)));
              return;
            }
            await _guard(
              context,
              () => c.changeDisplayName(v),
              done: l.accountSaved,
            );
          },
        ),
        ListTile(
          key: const Key('account-username'),
          title: Text(l.accountUsername),
          subtitle: Text(
            canChange || next == null
                ? '@${me.username ?? ''}'
                : '@${me.username ?? ''}\n'
                      '${l.accountUsernameNextChange(DateFormat.yMMMd().format(Myt.wall(next)))}',
          ),
          isThreeLine: !canChange && next != null,
          trailing: canChange ? const Icon(Icons.edit_outlined) : null,
          enabled: canChange,
          onTap: !canChange
              ? null
              : () async {
                  final v = await _ask(
                    context,
                    title: l.accountChangeUsername,
                    initial: me.username ?? '',
                    body: l.errorUsernameTooSoon,
                    prefix: '@',
                  );
                  if (v == null || !context.mounted) return;
                  if (!AccountRules.isValidUsername(v)) {
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(SnackBar(content: Text(l.usernameInvalid)));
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
          ListTile(title: Text(l.accountEmail), subtitle: Text(me.email!)),
        const Divider(),
        ListTile(
          key: const Key('account-sign-out'),
          leading: const Icon(Icons.logout),
          title: Text(l.accountSignOut),
          subtitle: Text(l.accountSignOutBody),
          onTap: () => _guard(context, c.signOut),
        ),
        ListTile(
          key: const Key('account-delete'),
          leading: Icon(
            Icons.delete_forever_outlined,
            color: BoLuiColors.of(context).danger,
          ),
          title: Text(
            l.accountDelete,
            style: TextStyle(color: BoLuiColors.of(context).danger),
          ),
          onTap: () async {
            final typed = await showDialog<String>(
              context: context,
              builder: (_) => _DeleteDialog(me: me),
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

/// BR-ACC-08: the button works only once the username is typed.
class _DeleteDialog extends StatefulWidget {
  const _DeleteDialog({required this.me});

  final Me me;

  @override
  State<_DeleteDialog> createState() => _DeleteDialogState();
}

class _DeleteDialogState extends State<_DeleteDialog> {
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
    return AlertDialog(
      title: Text(l.accountDelete),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(l.accountDeleteBody),
          TextField(
            key: const Key('delete-username'),
            controller: _c,
            autocorrect: false,
            decoration: InputDecoration(
              prefixText: '@',
              hintText: widget.me.username,
            ),
            onChanged: (_) => setState(() {}),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        FilledButton(
          key: const Key('delete-confirm'),
          style: FilledButton.styleFrom(
            backgroundColor: BoLuiColors.of(context).danger,
            foregroundColor: Colors.white,
          ),
          onPressed: ok ? () => Navigator.pop(context, _c.text) : null,
          child: Text(l.accountDeleteConfirm),
        ),
      ],
    );
  }
}
