import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/app_state.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/di/repositories.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/category_widgets.dart';
import '../../../../core/widgets/input_sheets.dart';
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
    final snack = _undoSnack = messenger.showSnackBar(
      SnackBar(
        persist: false,
        key: const Key('undo-snack'),
        content: Text(text),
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
    final add = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.addToMyAccountsTitle(name)),
        content: Text(l.addToMyAccountsBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l.cancel),
          ),
          TextButton(
            key: const Key('add-my-account'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l.add),
          ),
        ],
      ),
    );
    if (add == true &&
        mounted &&
        await _controller.addToMyAccounts(name) &&
        mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l.addedToMyAccounts)));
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
    final c = BoLuiColors.of(context);
    final state = ref.watch(checkPaymentsControllerProvider);
    final categories = ref.watch(categoryMapProvider);
    final now = ref.watch(clockProvider).now();
    ref.listen(confirmResultsProvider, (_, next) {
      if (next.value == ConfirmResult.alreadySaved) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(l.alreadySaved)));
      }
    });

    final cards = state.cards;
    if (cards != null) {
      final total = cards.length + state.handled;
      if (total > _total) _total = total;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(l.checkPaymentsTitle),
        actions: [
          if (state.canSaveAll)
            Padding(
              padding: const EdgeInsets.only(right: BoLuiSpace.s),
              child: TextButton(
                key: const Key('save-all'),
                onPressed: _saveAll,
                child: Text(l.saveAll),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: cards == null
            ? const Center(child: CircularProgressIndicator())
            : cards.isEmpty
            ? _Empty(onHome: () => context.go(Routes.home))
            : Column(
                children: [
                  Text(
                    l.checkCounter(
                      (state.handled + 1).clamp(1, _total),
                      _total,
                    ),
                    key: const Key('check-counter'),
                    style: BoLuiType.label.copyWith(color: c.muted),
                  ),
                  const SizedBox(height: BoLuiSpace.s),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: BoLuiSpace.m,
                      ),
                      child: Stack(
                        children: [
                          if (cards.length > 1)
                            Positioned.fill(
                              top: 12,
                              left: 8,
                              right: 8,
                              child: Opacity(
                                opacity: 0.5,
                                child: CheckCard(
                                  key: ValueKey(
                                    'behind-${cards[1].payment.id}',
                                  ),
                                  card: cards[1],
                                  categories: categories,
                                  now: now,
                                  elevated: false,
                                  actions: _actions(cards[1]),
                                ),
                              ),
                            ),
                          Positioned.fill(
                            child: _SwipeCard(
                              key: ValueKey('swipe-${cards.first.payment.id}'),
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
                          ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(BoLuiSpace.m),
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            key: const Key('not-a-payment'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: c.danger,
                              side: BorderSide(color: c.danger),
                            ),
                            onPressed: () => _swipe(cards.first, save: false),
                            child: Text(l.notAPayment),
                          ),
                        ),
                        const SizedBox(width: BoLuiSpace.m),
                        Expanded(
                          child: FilledButton(
                            key: const Key('save-payment'),
                            onPressed: cards.first.canSave
                                ? () => _swipe(cards.first, save: true)
                                : null,
                            child: Text(l.savePayment),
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
    final c = BoLuiColors.of(context);
    return Dismissible(
      key: ValueKey('dismiss-${card.payment.id}'),
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.startToEnd && !card.canSave) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(blockedMessage)));
          return false;
        }
        return true;
      },
      onDismissed: (direction) =>
          onSwipe(direction == DismissDirection.startToEnd),
      background: _SwipeHint(
        color: c.received,
        icon: Icons.check,
        alignment: Alignment.centerLeft,
      ),
      secondaryBackground: _SwipeHint(
        color: c.danger,
        icon: Icons.close,
        alignment: Alignment.centerRight,
      ),
      child: child,
    );
  }
}

class _SwipeHint extends StatelessWidget {
  const _SwipeHint({
    required this.color,
    required this.icon,
    required this.alignment,
  });

  final Color color;
  final IconData icon;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) => Container(
    alignment: alignment,
    padding: const EdgeInsets.symmetric(horizontal: BoLuiSpace.l),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.15),
      borderRadius: BorderRadius.circular(BoLuiSpace.cardRadius),
    ),
    child: Icon(icon, color: color, size: 32),
  );
}

class _Empty extends StatelessWidget {
  const _Empty({required this.onHome});

  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = BoLuiColors.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(BoLuiSpace.l),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.task_alt, size: 48, color: c.received),
            const SizedBox(height: BoLuiSpace.m),
            Text(l.allCaughtUp, style: BoLuiType.title),
            const SizedBox(height: BoLuiSpace.s),
            Text(
              l.allCaughtUpBody,
              style: BoLuiType.body.copyWith(color: c.muted),
            ),
            const SizedBox(height: BoLuiSpace.l),
            OutlinedButton(onPressed: onHome, child: Text(l.backHome)),
          ],
        ),
      ),
    );
  }
}
