import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/repositories.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/input_sheets.dart';
import '../../../capture/domain/entities/my_account.dart';

/// My accounts, live (BR-OWN-02).
final myAccountsProvider = StreamProvider.autoDispose<List<MyAccount>>(
  (ref) => ref.watch(myAccountsRepositoryProvider).watchAll(),
);

/// Settings → My accounts (BR-OWN-02): the names the user's own transfers
/// show. A payment to or from one of them is an own transfer (BR-OWN-01).
class MyAccountsScreen extends ConsumerWidget {
  const MyAccountsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = BoLuiColors.of(context);
    final async = ref.watch(myAccountsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l.settingsMyAccounts)),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('my-account-add'),
        icon: const Icon(Icons.add),
        label: Text(l.addMyAccount),
        onPressed: () => _add(context, ref),
      ),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(child: Text(l.loadFailed)),
        data: (accounts) => ListView(
          padding: const EdgeInsets.only(bottom: 96),
          children: [
            Padding(
              padding: const EdgeInsets.all(BoLuiSpace.m),
              child: Text(
                l.myAccountsBody,
                style: BoLuiType.body.copyWith(color: c.muted),
              ),
            ),
            if (accounts.isEmpty)
              Padding(
                padding: const EdgeInsets.all(BoLuiSpace.m),
                child: Text(
                  l.myAccountsEmpty,
                  key: const Key('my-accounts-empty'),
                ),
              ),
            for (final a in accounts)
              ListTile(
                key: Key('my-account-${a.id}'),
                leading: const Icon(Icons.account_balance_wallet_outlined),
                title: Text(a.label),
                trailing: IconButton(
                  key: Key('my-account-remove-${a.id}'),
                  tooltip: l.remove,
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => _remove(context, ref, a),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final l = context.l10n;
    final label = await InputSheets.text(
      context,
      title: l.addMyAccount,
      hint: l.myAccountNameHint,
    );
    if (label == null || label.trim().isEmpty) return;
    final added = await ref.read(myAccountsRepositoryProvider).add(label);
    if (!context.mounted || added != null) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l.myAccountExists)));
  }

  Future<void> _remove(BuildContext context, WidgetRef ref, MyAccount a) async {
    final l = context.l10n;
    await ref.read(myAccountsRepositoryProvider).remove(a.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l.myAccountRemoved(a.label))));
  }
}
