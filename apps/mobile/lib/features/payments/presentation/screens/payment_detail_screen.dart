import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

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
import '../../../../core/widgets/ui/ui.dart';
import '../../../capture/domain/rules/card_mask.dart';
import '../../../capture/domain/rules/counterparty_class.dart';
import '../../../categories/domain/entities/category.dart';
import '../../domain/entities/payment.dart';
import '../../domain/entities/payment_type.dart';
import '../providers/payment_providers.dart';
import '../widgets/choice_sheet.dart';

/// Payment (spec 10.1): all fields, own transfer, hide from leaderboards,
/// delete and Share.
class PaymentDetailScreen extends ConsumerWidget {
  const PaymentDetailScreen({super.key, required this.paymentId});

  final String paymentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final async = ref.watch(paymentByIdProvider(paymentId));
    final p = async.value;
    return Scaffold(
      // Text is typed in sheets, which lift themselves over the keyboard.
      resizeToAvoidBottomInset: false,
      appBar: AppTopBar(
        title: l.paymentTitle,
        action: IconButton(
          key: const Key('payment-delete'),
          tooltip: l.delete,
          icon: const Icon(PhosphorIconsRegular.trash),
          onPressed: p == null ? null : () => _delete(context, ref, p),
        ),
      ),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(
          child: EmptyState(
            icon: PhosphorIconsRegular.warningCircle,
            title: l.activityLoadFailedTitle,
            body: l.loadFailed,
          ),
        ),
        data: (p) => p == null
            ? Center(
                child: EmptyState(
                  icon: PhosphorIconsRegular.receipt,
                  title: l.paymentNotFound,
                ),
              )
            : _Body(payment: p),
      ),
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, Payment p) async {
    final l = context.l10n;
    final ok = await showChoiceSheet<bool>(
      context,
      title: l.deletePaymentTitle,
      body: l.deletePaymentBody,
      choices: [
        SheetChoice(
          key: const Key('confirm-delete'),
          label: l.delete,
          value: true,
          style: SheetChoiceStyle.destructive,
        ),
        SheetChoice(label: l.cancel, value: false),
      ],
    );
    if (ok != true || !context.mounted) return;
    // BR-PST-05: a post is a snapshot; ask before deleting it too.
    final postIds = await ref.read(postLinksRepositoryProvider).postIdsOf(p.id);
    var deletePosts = false;
    if (postIds.isNotEmpty && context.mounted) {
      deletePosts =
          await showChoiceSheet<bool>(
            context,
            title: l.deleteAlsoPostTitle,
            body: l.deleteAlsoPostBody,
            choices: [
              SheetChoice(
                key: const Key('delete-post-too'),
                label: l.deletePostToo,
                value: true,
                style: SheetChoiceStyle.destructive,
              ),
              SheetChoice(
                key: const Key('keep-post'),
                label: l.deleteKeepPost,
                value: false,
              ),
            ],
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
        showToast(context, l.deletePostFailed, error: true);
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
    final c = context.colors;
    final p = payment;
    final repo = ref.read(paymentRepositoryProvider);
    final categories = ref.watch(categoryMapProvider);
    final category = categories[p.categoryId];
    final received = p.type == PaymentType.received;
    final person = p.counterpartyClass == CounterpartyClass.person;
    final now = ref.watch(clockProvider).now();
    final app = p.sourcePackage == null
        ? null
        : ref.watch(appLabelsProvider(p.sourcePackage!)).value;
    final note = p.note ?? '';

    Future<void> save(Payment edited) => repo.update(edited);

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.only(bottom: AppSpace.s24),
            children: [
              const SizedBox(height: AppSpace.s16),
              Center(
                child: CategoryIcon(category: category, size: AppSpace.s56),
              ),
              const SizedBox(height: AppSpace.s16),
              Center(
                child: InkWell(
                  key: const Key('detail-amount'),
                  borderRadius: BorderRadius.circular(AppRadius.r8),
                  onTap: () async {
                    final v = await InputSheets.amount(
                      context,
                      initial: p.amount,
                    );
                    if (v != null) await save(p.copyWith(amount: v));
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.s8,
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        Money.signed(p.amount, received: received),
                        style: AppText.money(AppText.display3).copyWith(
                          color: p.ownTransfer
                              ? c.fgMuted
                              : (received ? c.fgPositive : c.fg),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (p.ownTransfer) ...[
                const SizedBox(height: AppSpace.s8),
                Center(
                  child: StatusPill(
                    label: l.ownTransfer,
                    icon: PhosphorIconsBold.arrowsLeftRight,
                  ),
                ),
              ],
              const SizedBox(height: AppSpace.s16),
              Center(
                child: SegmentedTabs<PaymentType>(
                  key: const Key('detail-type'),
                  segments: {
                    PaymentType.spent: l.spent,
                    PaymentType.received: l.received,
                  },
                  selected: p.type,
                  onChanged: (t) {
                    if (t == p.type) return;
                    // BR-CAT-01: a category is for one type only.
                    save(p.copyWith(type: t, categoryId: null));
                  },
                ),
              ),
              const SizedBox(height: AppSpace.s16),
              ListCell.navigation(
                key: const Key('detail-shop'),
                media: IconCircle(
                  person
                      ? PhosphorIconsRegular.user
                      : PhosphorIconsRegular.storefront,
                ),
                title: p.counterpartyName.isEmpty
                    ? l.unknownShop
                    : p.counterpartyName,
                // A person is who paid or was paid, not a shop.
                description: !person
                    ? l.fieldShop
                    : received
                    ? l.fieldFrom
                    : l.fieldPaidTo,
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
              ListCell.navigation(
                key: const Key('detail-category'),
                media: CategoryIcon(category: category),
                title: category?.name ?? l.uncategorized,
                description: l.fieldCategory,
                onTap: () => _changeCategory(context, ref, p),
              ),
              ListCell.navigation(
                key: const Key('detail-datetime'),
                media: const IconCircle(PhosphorIconsRegular.calendarBlank),
                title: DateLabels.dayTime(p.paidAt, now: now),
                description: l.fieldDateTime,
                onTap: () async {
                  final ms = await InputSheets.dateTime(
                    context,
                    initialMs: p.paidAt,
                  );
                  if (ms != null) await save(p.copyWith(paidAt: ms));
                },
              ),
              ListCell.navigation(
                key: const Key('detail-note'),
                media: const IconCircle(PhosphorIconsRegular.notePencil),
                title: note.isEmpty ? l.noteHint : note,
                description: l.fieldNote,
                onTap: () async {
                  final v = await InputSheets.text(
                    context,
                    title: l.fieldNote,
                    initial: note,
                    maxLength: 280,
                  );
                  if (v != null) {
                    await save(p.copyWith(note: v.isEmpty ? null : v));
                  }
                },
              ),
              ListCell(
                media: IconCircle(
                  p.source == PaymentSource.manual
                      ? PhosphorIconsRegular.handCoins
                      : PhosphorIconsRegular.bellSimple,
                ),
                title: p.source == PaymentSource.manual
                    ? l.sourceManual
                    : l.sourceNotification(app ?? p.sourcePackage ?? ''),
                description: l.fieldSource,
              ),
              SectionHeader(title: l.paymentOptionsHeader),
              ListCell.toggle(
                key: const Key('detail-own-transfer'),
                media: const IconCircle(PhosphorIconsRegular.arrowsLeftRight),
                title: l.ownTransfer,
                description: l.ownTransferSwitchHint,
                value: p.ownTransfer,
                onChanged: (v) => repo.setOwnTransfer(p.id, v),
              ),
              ListCell.toggle(
                key: const Key('detail-hide'),
                media: const IconCircle(PhosphorIconsRegular.eyeSlash),
                title: l.hideFromLeaderboards,
                description: l.hideFromLeaderboardsHint,
                value: p.hiddenFromLeaderboards,
                onChanged: (v) => repo.setHiddenFromLeaderboards(p.id, v),
              ),
              if ((p.rawNotificationText ?? '').isNotEmpty) ...[
                SectionHeader(title: l.rawNotification),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.gutter,
                  ),
                  child: AppCard(
                    style: AppCardStyle.filled,
                    child: Text(
                      maskCardDigits(p.rawNotificationText!),
                      key: const Key('detail-raw'),
                      style: AppText.label2.copyWith(color: c.fg),
                    ),
                  ),
                ),
              ],
              if (p.counterpartyKey.isNotEmpty) _CounterpartyKind(payment: p),
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.gutter,
              AppSpace.s12,
              AppSpace.gutter,
              AppSpace.s16,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // BR-PST-01: own transfers are not shared.
                if (p.ownTransfer) ...[
                  Text(
                    l.shareOwnTransfer,
                    key: const Key('detail-share-own-transfer'),
                    textAlign: TextAlign.center,
                    style: AppText.legal.copyWith(color: c.fgMuted),
                  ),
                  const SizedBox(height: AppSpace.s8),
                ],
                PrimaryButton(
                  key: const Key('detail-share'),
                  icon: PhosphorIconsBold.export,
                  label: l.share,
                  onPressed: p.ownTransfer
                      ? null
                      : () => context.pushOnce(Routes.share(p.id)),
                ),
              ],
            ),
          ),
        ),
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
            await showChoiceSheet<bool>(
              context,
              title: l.changeAllTitle(n, p.counterpartyName),
              choices: [
                SheetChoice(
                  key: const Key('change-all'),
                  label: l.changeAll,
                  value: true,
                  style: SheetChoiceStyle.primary,
                ),
                SheetChoice(
                  key: const Key('only-this-one'),
                  label: l.onlyThisOne,
                  value: false,
                ),
              ],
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
    final c = context.colors;
    final p = payment;
    void pick(CounterpartyClass k) {
      if (k == p.counterpartyClass) return;
      ref
          .read(paymentRepositoryProvider)
          .setCounterpartyClass(p.counterpartyKey, k);
    }

    Widget option(Key key, CounterpartyClass k, IconData icon, String title) {
      final on = p.counterpartyClass == k;
      return Semantics(
        selected: on,
        child: ListCell(
          key: key,
          media: on ? IconCircle.primary(icon) : IconCircle(icon),
          title: title,
          end: on
              ? Icon(
                  PhosphorIconsBold.check,
                  size: AppSize.iconM - 4,
                  color: c.fgPrimary,
                )
              : null,
          onTap: () => pick(k),
        ),
      );
    }

    return Column(
      key: const Key('detail-counterparty-kind'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title: l.counterpartyKind),
        option(
          const Key('kind-shop'),
          CounterpartyClass.business,
          PhosphorIconsRegular.storefront,
          l.thisIsAShop,
        ),
        option(
          const Key('kind-person'),
          CounterpartyClass.person,
          PhosphorIconsRegular.user,
          l.thisIsAPerson,
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.gutter,
            AppSpace.s4,
            AppSpace.gutter,
            0,
          ),
          child: Text(
            l.counterpartyKindHint,
            style: AppText.legal.copyWith(color: c.fgMuted),
          ),
        ),
      ],
    );
  }
}
