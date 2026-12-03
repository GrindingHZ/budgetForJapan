import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/app_state.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/di/repositories.dart';
import '../../../../core/di/social.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/network/api_error.dart';
import '../../../../core/router/push_once.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/date_labels.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/category_widgets.dart';
import '../../../../core/widgets/input_sheets.dart';
import '../../../capture/domain/rules/card_mask.dart';
import '../../../capture/domain/rules/counterparty_class.dart';
import '../../../categories/domain/entities/category.dart';
import '../../domain/entities/payment.dart';
import '../../domain/entities/payment_type.dart';
import '../providers/payment_providers.dart';

/// Payment (spec 10.1): all fields, own transfer, hide from leaderboards,
/// delete and Share.
class PaymentDetailScreen extends ConsumerWidget {
  const PaymentDetailScreen({super.key, required this.paymentId});

  final String paymentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final async = ref.watch(paymentByIdProvider(paymentId));
    return Scaffold(
      appBar: AppBar(
        title: Text(l.paymentTitle),
        actions: [
          IconButton(
            key: const Key('payment-delete'),
            tooltip: l.delete,
            icon: const Icon(Icons.delete_outline),
            onPressed: async.value == null
                ? null
                : () => _delete(context, ref, async.value!),
          ),
        ],
      ),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(child: Text(l.loadFailed)),
        data: (p) => p == null
            ? Center(child: Text(l.paymentNotFound))
            : _Body(payment: p),
      ),
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, Payment p) async {
    final l = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.deletePaymentTitle),
        content: Text(l.deletePaymentBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l.cancel),
          ),
          TextButton(
            key: const Key('confirm-delete'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l.delete),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    // BR-PST-05: a post is a snapshot; ask before deleting it too.
    final postIds = await ref.read(postLinksRepositoryProvider).postIdsOf(p.id);
    var deletePosts = false;
    if (postIds.isNotEmpty && context.mounted) {
      deletePosts =
          await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              title: Text(l.deleteAlsoPostTitle),
              content: Text(l.deleteAlsoPostBody),
              actions: [
                TextButton(
                  key: const Key('keep-post'),
                  onPressed: () => Navigator.pop(context, false),
                  child: Text(l.deleteKeepPost),
                ),
                TextButton(
                  key: const Key('delete-post-too'),
                  onPressed: () => Navigator.pop(context, true),
                  child: Text(l.deletePostToo),
                ),
              ],
            ),
          ) ??
          false;
    }
    if (!context.mounted) return;
    final undo = await ref.read(paymentRepositoryProvider).delete(p.id);
    if (deletePosts) {
      final posts = ref.read(postsRepositoryProvider);
      final links = ref.read(postLinksRepositoryProvider);
      var failed = false;
      for (final id in postIds) {
        try {
          await posts.delete(id);
          await links.removePost(id);
        } on ApiFailure catch (f) {
          // Already gone: forget it.
          if (f.code == ApiErrorCode.notFound) {
            await links.removePost(id);
          } else {
            failed = true;
          }
        } catch (_) {
          failed = true;
        }
      }
      if (failed && context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l.deletePostFailed)));
      }
    }
    if (!context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(
      SnackBar(
        persist: false,
        content: Text(l.paymentDeleted),
        action: undo == null
            ? null
            : SnackBarAction(label: l.undo, onPressed: () => undo.undo()),
      ),
    );
    await Navigator.of(context).maybePop();
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.payment});

  final Payment payment;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = BoLuiColors.of(context);
    final p = payment;
    final repo = ref.read(paymentRepositoryProvider);
    final categories = ref.watch(categoryMapProvider);
    final category = categories[p.categoryId];
    final received = p.type == PaymentType.received;
    final now = ref.watch(clockProvider).now();
    final app = p.sourcePackage == null
        ? null
        : ref.watch(appLabelsProvider(p.sourcePackage!)).value;

    Future<void> save(Payment edited) => repo.update(edited);

    return ListView(
      padding: const EdgeInsets.all(BoLuiSpace.m),
      children: [
        InkWell(
          key: const Key('detail-amount'),
          onTap: () async {
            final v = await InputSheets.amount(context, initial: p.amount);
            if (v != null) await save(p.copyWith(amount: v));
          },
          child: Text(
            Money.signed(p.amount, received: received),
            style: BoLuiType.display.copyWith(
              color: p.ownTransfer
                  ? c.muted
                  : (received ? c.received : c.spent),
            ),
          ),
        ),
        if (p.ownTransfer)
          Padding(
            padding: const EdgeInsets.only(top: BoLuiSpace.xs),
            child: Text(
              l.ownTransfer,
              style: BoLuiType.label.copyWith(color: c.muted),
            ),
          ),
        const SizedBox(height: BoLuiSpace.m),
        SegmentedButton<PaymentType>(
          key: const Key('detail-type'),
          segments: [
            ButtonSegment(value: PaymentType.spent, label: Text(l.spent)),
            ButtonSegment(value: PaymentType.received, label: Text(l.received)),
          ],
          selected: {p.type},
          onSelectionChanged: (s) {
            if (s.first == p.type) return;
            // BR-CAT-01: a category is for one type only.
            save(p.copyWith(type: s.first, categoryId: null));
          },
        ),
        const SizedBox(height: BoLuiSpace.m),
        Card(
          child: Column(
            children: [
              _Row(
                key: const Key('detail-shop'),
                label: l.fieldShop,
                value: p.counterpartyName.isEmpty
                    ? l.unknownShop
                    : p.counterpartyName,
                onTap: () async {
                  final v = await InputSheets.text(
                    context,
                    title: l.fieldShop,
                    initial: p.counterpartyName,
                    hint: l.shopHint,
                  );
                  if (v != null) await save(p.copyWith(counterpartyName: v));
                },
              ),
              _Row(
                key: const Key('detail-category'),
                label: l.fieldCategory,
                leading: CategoryDot(category: category),
                value: category?.name ?? l.uncategorized,
                onTap: () => _changeCategory(context, ref, p),
              ),
              _Row(
                key: const Key('detail-datetime'),
                label: l.fieldDateTime,
                value: DateLabels.dayTime(p.paidAt, now: now),
                onTap: () async {
                  final ms = await InputSheets.dateTime(
                    context,
                    initialMs: p.paidAt,
                  );
                  if (ms != null) await save(p.copyWith(paidAt: ms));
                },
              ),
              _Row(
                key: const Key('detail-note'),
                label: l.fieldNote,
                value: (p.note ?? '').isEmpty ? l.noteHint : p.note!,
                onTap: () async {
                  final v = await InputSheets.text(
                    context,
                    title: l.fieldNote,
                    initial: p.note ?? '',
                    maxLength: 280,
                  );
                  if (v != null) {
                    await save(p.copyWith(note: v.isEmpty ? null : v));
                  }
                },
              ),
              _Row(
                label: l.fieldSource,
                value: p.source == PaymentSource.manual
                    ? l.sourceManual
                    : l.sourceNotification(app ?? p.sourcePackage ?? ''),
              ),
            ],
          ),
        ),
        const SizedBox(height: BoLuiSpace.m),
        Card(
          child: Column(
            children: [
              SwitchListTile(
                key: const Key('detail-own-transfer'),
                title: Text(l.ownTransfer),
                subtitle: Text(l.ownTransferSwitchHint),
                value: p.ownTransfer,
                onChanged: (v) => repo.setOwnTransfer(p.id, v),
              ),
              SwitchListTile(
                key: const Key('detail-hide'),
                title: Text(l.hideFromLeaderboards),
                subtitle: Text(l.hideFromLeaderboardsHint),
                value: p.hiddenFromLeaderboards,
                onChanged: (v) => repo.setHiddenFromLeaderboards(p.id, v),
              ),
            ],
          ),
        ),
        if ((p.rawNotificationText ?? '').isNotEmpty) ...[
          const SizedBox(height: BoLuiSpace.m),
          Text(
            l.rawNotification,
            style: BoLuiType.label.copyWith(color: c.muted),
          ),
          const SizedBox(height: BoLuiSpace.xs),
          Text(
            maskCardDigits(p.rawNotificationText!),
            key: const Key('detail-raw'),
            style: BoLuiType.caption,
          ),
        ],
        const SizedBox(height: BoLuiSpace.l),
        // BR-PST-01: own transfers are not shared.
        FilledButton.icon(
          key: const Key('detail-share'),
          onPressed: p.ownTransfer
              ? null
              : () => context.pushOnce(Routes.share(p.id)),
          icon: const Icon(Icons.ios_share),
          label: Text(l.share),
        ),
        if (p.ownTransfer)
          Padding(
            padding: const EdgeInsets.only(top: BoLuiSpace.xs),
            child: Text(
              l.shareOwnTransfer,
              key: const Key('detail-share-own-transfer'),
              style: BoLuiType.caption.copyWith(color: c.muted),
            ),
          ),
        if (p.counterpartyKey.isNotEmpty) ...[
          const SizedBox(height: BoLuiSpace.m),
          _CounterpartyKind(payment: p),
        ],
      ],
    );
  }

  /// BR-CAT-06: a new category asks "Also change the past N payments to …?".
  Future<void> _changeCategory(
    BuildContext context,
    WidgetRef ref,
    Payment p,
  ) async {
    final l = context.l10n;
    final repo = ref.read(paymentRepositoryProvider);
    final all = ref.read(categoriesProvider).value ?? const <Category>[];
    final used = await repo.watchMostUsedCategoryIds(p.type, 3).first;
    if (!context.mounted) return;
    final picked = await CategorySheet.show(
      context,
      categories: [
        for (final c in all)
          if (c.type == p.type && !c.archived) c,
      ],
      mostUsedIds: used,
      selectedId: p.categoryId,
    );
    if (picked == null || !context.mounted) return;
    final categoryId = picked == CategorySheet.none ? null : picked;
    if (categoryId == p.categoryId) return;
    var applyToPast = false;
    if (categoryId != null && p.counterpartyKey.isNotEmpty) {
      final n = await repo.countPastForCounterparty(
        counterpartyKey: p.counterpartyKey,
        type: p.type,
        categoryId: categoryId,
        excludeId: p.id,
      );
      if (n > 0 && context.mounted) {
        applyToPast =
            await showDialog<bool>(
              context: context,
              builder: (context) => AlertDialog(
                title: Text(l.changeAllTitle(n, p.counterpartyName)),
                actions: [
                  TextButton(
                    key: const Key('only-this-one'),
                    onPressed: () => Navigator.pop(context, false),
                    child: Text(l.onlyThisOne),
                  ),
                  TextButton(
                    key: const Key('change-all'),
                    onPressed: () => Navigator.pop(context, true),
                    child: Text(l.changeAll),
                  ),
                ],
              ),
            ) ??
            false;
      }
    }
    final undo = await repo.recategorise(
      p.id,
      categoryId,
      applyToPast: applyToPast,
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        persist: false,
        content: Text(
          undo.changed > 0 ? l.pastChanged(undo.changed) : l.categoryChanged,
        ),
        action: SnackBarAction(label: l.undo, onPressed: () => undo.undo()),
      ),
    );
  }
}

/// BR-KEY-02: "This is a shop" / "This is a person". The user's setting wins
/// for this shop from now on; only shops go to the crowd and AI (BR-KEY-03).
class _CounterpartyKind extends ConsumerWidget {
  const _CounterpartyKind({required this.payment});

  final Payment payment;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = BoLuiColors.of(context);
    final p = payment;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(BoLuiSpace.m),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.counterpartyKind, style: BoLuiType.label),
            const SizedBox(height: BoLuiSpace.s),
            SegmentedButton<CounterpartyClass>(
              key: const Key('detail-counterparty-kind'),
              emptySelectionAllowed: true,
              segments: [
                ButtonSegment(
                  value: CounterpartyClass.business,
                  label: Text(l.thisIsAShop, key: const Key('kind-shop')),
                ),
                ButtonSegment(
                  value: CounterpartyClass.person,
                  label: Text(l.thisIsAPerson, key: const Key('kind-person')),
                ),
              ],
              selected: p.counterpartyClass == CounterpartyClass.unknown
                  ? const {}
                  : {p.counterpartyClass},
              onSelectionChanged: (s) {
                if (s.isEmpty || s.first == p.counterpartyClass) return;
                ref
                    .read(paymentRepositoryProvider)
                    .setCounterpartyClass(p.counterpartyKey, s.first);
              },
            ),
            const SizedBox(height: BoLuiSpace.xs),
            Text(
              l.counterpartyKindHint,
              style: BoLuiType.caption.copyWith(color: c.muted),
            ),
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    super.key,
    required this.label,
    required this.value,
    this.onTap,
    this.leading,
  });

  final String label;
  final String value;
  final VoidCallback? onTap;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final c = BoLuiColors.of(context);
    return ListTile(
      onTap: onTap,
      title: Text(label, style: BoLuiType.caption.copyWith(color: c.muted)),
      subtitle: Row(
        children: [
          if (leading != null) ...[
            leading!,
            const SizedBox(width: BoLuiSpace.s),
          ],
          Expanded(
            child: Text(value, style: BoLuiType.body.copyWith(color: c.ink)),
          ),
        ],
      ),
      trailing: onTap == null
          ? null
          : const Icon(Icons.edit_outlined, size: 18),
    );
  }
}
