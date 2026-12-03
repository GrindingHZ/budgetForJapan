import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/di/app_state.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/di/repositories.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/category_widgets.dart';
import '../../../../core/widgets/input_sheets.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../../categories/domain/entities/category.dart';
import '../../domain/payment_checks.dart';
import '../providers/check_payments_controller.dart';
import '../widgets/check_card.dart';

/// Check payments (spec 4): one card stack, swipe right to save, left for Not a
/// payment, Undo for 6 s, Save all when every card is sure.
class CheckPaymentsScreen extends ConsumerStatefulWidget {
  const CheckPaymentsScreen({super.key});

  @override
  ConsumerState<CheckPaymentsScreen> createState() =>
      _CheckPaymentsScreenState();
}

class _CheckPaymentsScreenState extends ConsumerState<CheckPaymentsScreen>
    with WidgetsBindingObserver {
  int _total = 0;
  ScaffoldFeatureController<SnackBar, SnackBarClosedReason>? _undoSnack;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    // BR-CHK-02 / TC-CHK-03: going to the background writes the held swipe.
    if (s == AppLifecycleState.paused ||
        s == AppLifecycleState.inactive ||
        s == AppLifecycleState.hidden) {
      ref.read(checkPaymentsControllerProvider.notifier).flushHold();
      // The swipe is written, so its Undo can no longer bring the card back.
      if (_undoSnack != null) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
      }
    }
  }

  CheckPaymentsController get _controller =>
      ref.read(checkPaymentsControllerProvider.notifier);

  void _showUndo(String text) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    final c = context.colors;
    // Not showToast: the bar needs its key, persist: false and the hold window.
    final snack = _undoSnack = messenger.showSnackBar(
      SnackBar(
        persist: false,
        key: const Key('undo-snack'),
        // Over the swipe hint, never over Not a payment / Save.
        margin: const EdgeInsets.fromLTRB(
          AppSpace.gutter,
          0,
          AppSpace.gutter,
          AppSize.control + AppSpace.s16 + AppSpace.s12 + AppSpace.s4,
        ),
        content: Row(
          children: [
            Icon(
              PhosphorIconsFill.checkCircle,
              size: AppSize.iconM - 4,
              color: c.fgInverse,
            ),
            const SizedBox(width: AppSpace.s12),
            Expanded(child: Text(text)),
          ],
        ),
        duration: ref.read(paymentChecksProvider).holdWindow,
        action: SnackBarAction(
          label: context.l10n.undo,
          // The bar can outlive the screen: it moves to the next Scaffold.
          onPressed: () {
            if (mounted) _controller.undo();
          },
        ),
      ),
    );
    snack.closed.whenComplete(() {
      if (identical(_undoSnack, snack)) _undoSnack = null;
    });
  }

  void _swipe(CheckCardView card, {required bool save}) {
    final what = _controller.swipe(card.payment.id, save: save);
    if (what == null) return;
    final l = context.l10n;
    _showUndo(save ? l.paymentSavedSnack(what) : l.notAPaymentSnack(what));
  }

  void _saveAll() {
    final n = _controller.saveAll();
    if (n > 0) _showUndo(context.l10n.allSavedSnack(n));
  }

  Future<void> _more(CheckCardView card) async {
    final categories = ref.read(categoriesProvider).value ?? const <Category>[];
    final used = await ref
        .read(paymentRepositoryProvider)
        .watchMostUsedCategoryIds(card.payment.type, 3)
        .first;
    if (!mounted) return;
    final picked = await CategorySheet.show(
      context,
      categories: [
        for (final c in categories)
          if (c.type == card.payment.type && !c.archived) c,
      ],
      mostUsedIds: used,
      selectedId: card.pickedCategoryId,
    );
    if (picked == null || !mounted) return;
    await _controller.pickCategory(
      card.payment.id,
      picked == CategorySheet.none ? null : picked,
    );
  }

  Future<void> _ownTransfer(CheckCardView card, bool value) async {
    await _controller.setOwnTransfer(card.payment.id, value);
    final name = card.payment.merchant?.trim() ?? '';
    if (!value || name.isEmpty || !mounted) return;
    // BR-OWN-02: offer to add the counterparty to My accounts.
    final l = context.l10n;
    final add = await showAppBottomSheet<bool>(
      context: context,
      title: l.addToMyAccountsTitle(name),
      builder: (context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l.addToMyAccountsBody,
              style: AppText.body.copyWith(color: context.colors.fgMuted),
            ),
            const SizedBox(height: AppSpace.s24),
            PrimaryButton(
              key: const Key('add-my-account'),
              label: l.add,
              onPressed: () => Navigator.pop(context, true),
            ),
            const SizedBox(height: AppSpace.s12),
            SecondaryButton(
              label: l.cancel,
              onPressed: () => Navigator.pop(context, false),
            ),
          ],
        ),
      ),
    );
    if (add == true &&
        mounted &&
        await _controller.addToMyAccounts(name) &&
        mounted) {
      showToast(context, l.addedToMyAccounts);
    }
  }

  CheckCardActions _actions(CheckCardView card) {
    final p = card.payment;
    final l = context.l10n;
    return CheckCardActions(
      onType: (t) => _controller.setType(p.id, t),
      onAmount: () async {
        final v = await InputSheets.amount(context, initial: p.amount);
        if (v != null && mounted) await _controller.edit(p.copyWith(amount: v));
      },
      onShop: () async {
        final v = await InputSheets.text(
          context,
          title: l.fieldShop,
          initial: p.merchant ?? '',
          hint: l.shopHint,
        );
        if (v != null && mounted) {
          await _controller.edit(p.copyWith(merchant: v.isEmpty ? null : v));
        }
      },
      onCategory: (id) => _controller.pickCategory(p.id, id),
      onMoreCategories: () => _more(card),
      onDateTime: () async {
        final ms = await InputSheets.dateTime(context, initialMs: p.postTime);
        if (ms != null && mounted) {
          await _controller.edit(p.copyWith(postTime: ms));
        }
      },
      onOwnTransfer: (v) => _ownTransfer(card, v),
      onNote: () async {
        final v = await InputSheets.text(
          context,
          title: l.fieldNote,
          initial: p.note ?? '',
          hint: l.noteHint,
          maxLength: 280,
        );
        if (v != null && mounted) {
          await _controller.edit(p.copyWith(note: v.isEmpty ? null : v));
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final state = ref.watch(checkPaymentsControllerProvider);
    final categories = ref.watch(categoryMapProvider);
    final now = ref.watch(clockProvider).now();
    ref.listen(confirmResultsProvider, (_, next) {
      if (next.value == ConfirmResult.alreadySaved) {
        showToast(context, l.alreadySaved);
      }
    });

    final cards = state.cards;
    if (cards != null) {
      final total = cards.length + state.handled;
      if (total > _total) _total = total;
    }
    final canClose = ModalRoute.of(context)?.impliesAppBarDismissal ?? false;

    return Scaffold(
      // Text is typed in sheets, which lift themselves over the keyboard.
      resizeToAvoidBottomInset: false,
      appBar: AppTopBar(
        nav: canClose ? TopBarNav.close : TopBarNav.none,
        title: l.checkPaymentsTitle,
        action: state.canSaveAll
            ? TopBarPill(
                key: const Key('save-all'),
                icon: PhosphorIconsBold.checks,
                label: l.saveAll,
                onTap: _saveAll,
              )
            : null,
      ),
      body: SafeArea(
        top: false,
        child: cards == null
            ? const Center(child: CircularProgressIndicator())
            : cards.isEmpty
            ? Center(
                child: SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.s32,
                      vertical: AppSpace.s40,
                    ),
                    child: Column(
                      key: const Key('check-done'),
                      children: [
                        const Illustration(
                          BoLuiIllustration.allCaughtUp,
                          size: 200,
                        ),
                        const SizedBox(height: AppSpace.s24),
                        Text(
                          l.allCaughtUp,
                          textAlign: TextAlign.center,
                          style: AppText.title2.copyWith(
                            color: context.colors.fg,
                          ),
                        ),
                        const SizedBox(height: AppSpace.s8),
                        Text(
                          l.allCaughtUpBody,
                          textAlign: TextAlign.center,
                          style: AppText.body.copyWith(
                            color: context.colors.fgMuted,
                          ),
                        ),
                        const SizedBox(height: AppSpace.s24),
                        SecondaryButton(
                          key: const Key('back-home'),
                          label: l.backHome,
                          expand: false,
                          onPressed: () => context.go(Routes.home),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            : Column(
                children: [
                  _Progress(
                    index: (state.handled + 1).clamp(1, _total),
                    total: _total,
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpace.s16,
                      ),
                      child: LayoutBuilder(
                        builder: (context, box) => Align(
                          alignment: Alignment.topCenter,
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              maxHeight: box.maxHeight - _peek * 2,
                            ),
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                for (
                                  var i = (cards.length - 1).clamp(0, 2);
                                  i > 0;
                                  i--
                                )
                                  Positioned.fill(
                                    top: _peek * i,
                                    bottom: -_peek * i,
                                    left: AppSpace.s12 * i,
                                    right: AppSpace.s12 * i,
                                    child: _CardBehind(
                                      key: i == 1
                                          ? ValueKey(
                                              'behind-${cards[1].payment.id}',
                                            )
                                          : null,
                                    ),
                                  ),
                                _SwipeCard(
                                  key: ValueKey(
                                    'swipe-${cards.first.payment.id}',
                                  ),
                                  card: cards.first,
                                  onSwipe: (save) =>
                                      _swipe(cards.first, save: save),
                                  blockedMessage: l.directionUnclear,
                                  child: CheckCard(
                                    card: cards.first,
                                    categories: categories,
                                    now: now,
                                    actions: _actions(cards.first),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpace.gutter,
                      AppSpace.s16,
                      AppSpace.gutter,
                      0,
                    ),
                    child: Text(
                      l.checkSwipeHint,
                      textAlign: TextAlign.center,
                      style: AppText.legal.copyWith(
                        color: context.colors.fgMuted,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpace.gutter,
                      AppSpace.s12,
                      AppSpace.gutter,
                      AppSpace.s16,
                    ),
                    child: Row(
                      children: [
                        // Its natural width, so the label never truncates.
                        SecondaryButton(
                          key: const Key('not-a-payment'),
                          label: l.notAPayment,
                          expand: false,
                          onPressed: () => _swipe(cards.first, save: false),
                        ),
                        const SizedBox(width: AppSpace.s12),
                        Expanded(
                          child: PrimaryButton(
                            key: const Key('save-payment'),
                            label: l.save,
                            onPressed: cards.first.canSave
                                ? () => _swipe(cards.first, save: true)
                                : null,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

/// How far each waiting card behind the top one peeks out below it.
const _peek = AppSpace.s8;

/// The edge of a waiting card under the top one.
class _CardBehind extends StatelessWidget {
  const _CardBehind({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.bg,
        borderRadius: BorderRadius.circular(AppRadius.cardLarge),
        border: Border.all(color: c.line),
      ),
    );
  }
}

/// "2 of 5" with a thin bar under the top bar.
class _Progress extends StatelessWidget {
  const _Progress({required this.index, required this.total});

  final int index;
  final int total;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.gutter,
        AppSpace.s4,
        AppSpace.gutter,
        AppSpace.s16,
      ),
      child: Row(
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.pill),
              child: TweenAnimationBuilder<double>(
                // Fills with the cards done, so it is full only when all are.
                tween: Tween(end: total == 0 ? 0 : (index - 1) / total),
                duration: AppMotion.moderate3,
                curve: AppMotion.global,
                builder: (context, v, _) => LinearProgressIndicator(
                  value: v,
                  minHeight: AppSpace.s4,
                  color: c.bgPrimary,
                  backgroundColor: c.bgSecondary,
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpace.s12),
          Text(
            context.l10n.checkCounter(index, total),
            key: const Key('check-counter'),
            style: AppText.money(AppText.label1).copyWith(color: c.fgMuted),
          ),
        ],
      ),
    );
  }
}

/// The top card: swipe right to save, left for Not a payment. A card with
/// direction unclear does not save on a right swipe (BR-CHK-04).
class _SwipeCard extends StatelessWidget {
  const _SwipeCard({
    super.key,
    required this.card,
    required this.onSwipe,
    required this.child,
    required this.blockedMessage,
  });

  final CheckCardView card;
  final ValueChanged<bool> onSwipe;
  final Widget child;
  final String blockedMessage;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l = context.l10n;
    return Dismissible(
      key: ValueKey('dismiss-${card.payment.id}'),
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.startToEnd && !card.canSave) {
          showToast(context, blockedMessage);
          return false;
        }
        return true;
      },
      onDismissed: (direction) =>
          onSwipe(direction == DismissDirection.startToEnd),
      background: _SwipeHint(
        wash: c.bgPrimaryWash,
        color: c.fgPrimary,
        icon: PhosphorIconsBold.check,
        label: l.save,
        alignment: Alignment.centerLeft,
      ),
      secondaryBackground: _SwipeHint(
        wash: c.bgAlternate,
        color: c.fgMuted,
        icon: PhosphorIconsBold.x,
        label: l.notAPayment,
        alignment: Alignment.centerRight,
      ),
      child: SizedBox(width: double.infinity, child: child),
    );
  }
}

class _SwipeHint extends StatelessWidget {
  const _SwipeHint({
    required this.wash,
    required this.color,
    required this.icon,
    required this.label,
    required this.alignment,
  });

  final Color wash;
  final Color color;
  final IconData icon;
  final String label;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) => Container(
    alignment: alignment,
    padding: const EdgeInsets.symmetric(horizontal: AppSpace.s32),
    decoration: BoxDecoration(
      color: wash,
      borderRadius: BorderRadius.circular(AppRadius.cardLarge),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: AppSpace.s56,
          height: AppSpace.s56,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          child: Icon(icon, color: context.colors.bg, size: AppSize.iconL - 4),
        ),
        const SizedBox(height: AppSpace.s8),
        Text(label, style: AppText.label1.copyWith(color: color)),
      ],
    ),
  );
}
