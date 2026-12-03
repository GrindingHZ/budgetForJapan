import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/di/repositories.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/input_sheets.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../../capture/domain/entities/my_account.dart';
import '../../../../core/widgets/page_parts.dart';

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
    final c = context.colors;
    final async = ref.watch(myAccountsProvider);
    return Scaffold(
      // Text is typed in sheets, which lift themselves over the keyboard.
      resizeToAvoidBottomInset: false,
      appBar: const AppTopBar(),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.only(bottom: AppSpace.s24),
                children: [
                  LargeTitle(l.settingsMyAccounts, body: l.myAccountsBody),
                  const SizedBox(height: AppSpace.s16),
                  ...switch (async) {
                    AsyncData(value: final accounts) when accounts.isEmpty => [
                      EmptyState(
                        key: const Key('my-accounts-empty'),
                        icon: PhosphorIconsRegular.wallet,
                        title: l.myAccountsEmpty,
                      ),
                    ],
                    AsyncData(value: final accounts) => [
                      for (final a in accounts)
                        ListCell(
                          key: Key('my-account-${a.id}'),
                          media: const IconCircle(PhosphorIconsRegular.wallet),
                          title: a.label,
                          end: IconButton(
                            key: Key('my-account-remove-${a.id}'),
                            tooltip: l.remove,
                            icon: Icon(
                              PhosphorIconsRegular.trash,
                              color: c.fgMuted,
                            ),
                            onPressed: () => _remove(context, ref, a),
                          ),
                        ),
                    ],
                    AsyncError() => [
                      EmptyState(
                        icon: PhosphorIconsRegular.warningCircle,
                        title: l.loadFailed,
                      ),
                    ],
                    _ => [const SkeletonListCell(), const SkeletonListCell()],
                  },
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.gutter,
                AppSpace.s8,
                AppSpace.gutter,
                AppSpace.s16,
              ),
              child: PrimaryButton(
                key: const Key('my-account-add'),
                icon: PhosphorIconsBold.plus,
                label: l.addMyAccount,
                onPressed: () => _add(context, ref),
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
    showToast(context, l.myAccountExists, error: true);
  }

  Future<void> _remove(BuildContext context, WidgetRef ref, MyAccount a) async {
    final l = context.l10n;
    await ref.read(myAccountsRepositoryProvider).remove(a.id);
    if (!context.mounted) return;
    showToast(context, l.myAccountRemoved(a.label));
  }
}
