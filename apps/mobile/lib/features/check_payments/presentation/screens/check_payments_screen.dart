import 'dart:async';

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
import '../widgets/swipe_deck.dart';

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
  final _deck = GlobalKey<SwipeDeckState>();
  ScaffoldFeatureController<SnackBar, SnackBarClosedReason>? _undoSnack;

  /// Runs for the Undo window; the top-right Undo shows while it does.
  Timer? _undoWindow;

  /// The last single swipe, so Undo flies its card back in from that side.
  ({String id, bool save})? _last;
  SwipeFlyIn? _flyIn;

  /// A card is still flying off: the stack stays until it has gone.
  bool _flying = false;

  bool get _canUndo => _undoWindow?.isActive ?? false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _undoWindow?.cancel();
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
      if (_canUndo) setState(_endUndoWindow);
      if (_undoSnack != null) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
      }
    }
  }

  CheckPaymentsController get _controller =>
      ref.read(checkPaymentsControllerProvider.notifier);

  void _startUndoWindow() {
    _undoWindow?.cancel();
    _undoWindow = Timer(ref.read(paymentChecksProvider).holdWindow, () {
      if (mounted) setState(() => _last = null);
    });
  }

  void _endUndoWindow() {
    _undoWindow?.cancel();
    _undoWindow = null;
    _last = null;
  }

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
            if (mounted) _undo();
          },
        ),
      ),
    );
    snack.closed.whenComplete(() {
      if (identical(_undoSnack, snack)) _undoSnack = null;
    });
  }

  /// Holds the swipe of [card]; false when nothing was held.
  bool _swipe(CheckCardView card, {required bool save}) {
    final what = _controller.swipe(card.payment.id, save: save);
    if (what == null) return false;
    final l = context.l10n;
    setState(() {
      _last = (id: card.payment.id, save: save);
      _startUndoWindow();
    });
    _showUndo(save ? l.paymentSavedSnack(what) : l.notAPaymentSnack(what));
    return true;
  }

  /// The buttons play the same fly-off as a swipe.
  void _fly({required bool save}) {
    final deck = _deck.currentState;
    if (deck != null) {
      deck.fly(save: save);
    } else {
      final top = ref.read(checkPaymentsControllerProvider).cards?.firstOrNull;
      if (top != null) _swipe(top, save: save);
    }
  }

  void _saveAll() {
    final n = _controller.saveAll();
    if (n <= 0) return;
    setState(() {
      _last = null;
      _startUndoWindow();
    });
    _showUndo(context.l10n.allSavedSnack(n));
  }

  /// Brings the last swipe back; a single card flies in from where it left.
  void _undo() {
    final last = _last;
    setState(_endUndoWindow);
    if (!_controller.undo()) return;
    if (last != null) {
      setState(() => _flyIn = SwipeFlyIn(last.id, save: last.save));
    }
  }

  void _undoFromTop() {
    if (_undoSnack != null) ScaffoldMessenger.of(context).hideCurrentSnackBar();
    _undo();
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
    final top = cards?.firstOrNull;
    final canClose = ModalRoute.of(context)?.impliesAppBarDismissal ?? false;

    return Scaffold(
      // Text is typed in sheets, which lift themselves over the keyboard.
      resizeToAvoidBottomInset: false,
      appBar: AppTopBar(
        nav: canClose ? TopBarNav.close : TopBarNav.none,
        title: cards == null || cards.isEmpty
            ? null
            : l.checkLeft(cards.length),
        action: _canUndo || state.canSaveAll
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_canUndo)
                    TertiaryButton(
                      key: const Key('undo-top'),
                      label: l.undo,
                      compact: true,
                      onPressed: _undoFromTop,
                    ),
                  if (_canUndo && state.canSaveAll)
                    const SizedBox(width: AppSpace.s4),
                  if (state.canSaveAll)
                    TopBarPill(
                      key: const Key('save-all'),
                      icon: PhosphorIconsBold.checks,
                      label: l.saveAll,
                      onTap: _saveAll,
                    ),
                ],
              )
            : null,
      ),
      body: SafeArea(
        top: false,
        child: cards == null
            ? const Center(child: CircularProgressIndicator())
            : Stack(
                fit: StackFit.expand,
                children: [
                  // Under the last card while it flies off.
                  if (cards.isEmpty) const _AllCaughtUp(),
                  if (cards.isNotEmpty || _flying)
                    IgnorePointer(
                      ignoring: cards.isEmpty,
                      child: _stack(cards, top, categories, now),
                    ),
                ],
              ),
      ),
    );
  }

  Widget _stack(
    List<CheckCardView> cards,
    CheckCardView? top,
    Map<String, Category> categories,
    DateTime now,
  ) {
    final l = context.l10n;
    // The hint and buttons fade out with the last card; their space stays so
    // the card keeps its place as it flies.
    final still = MediaQuery.disableAnimationsOf(context);
    Widget below(Widget child) => AnimatedOpacity(
      opacity: cards.isEmpty ? 0 : 1,
      duration: still ? Duration.zero : AppMotion.fast3,
      curve: AppMotion.exitFunctional,
      child: child,
    );
    return Column(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.s16,
              AppSpace.s8,
              AppSpace.s16,
              0,
            ),
            child: SwipeDeck(
              key: _deck,
              cards: cards,
              flyIn: _flyIn,
              saveLabel: l.save,
              notAPaymentLabel: l.notAPayment,
              onSwipe: (card, save) => _swipe(card, save: save),
              onBlocked: () => showToast(context, l.directionUnclear),
              onBusyChanged: (busy) => setState(() => _flying = busy),
              cardBuilder: (card) => CheckCard(
                card: card,
                categories: categories,
                now: now,
                actions: _actions(card),
              ),
            ),
          ),
        ),
        below(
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
              style: AppText.legal.copyWith(color: context.colors.fgMuted),
            ),
          ),
        ),
        below(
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
                  onPressed: top == null ? null : () => _fly(save: false),
                ),
                const SizedBox(width: AppSpace.s12),
                Expanded(
                  child: PrimaryButton(
                    key: const Key('save-payment'),
                    label: l.save,
                    onPressed: top != null && top.canSave
                        ? () => _fly(save: true)
                        : null,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// The end of the stack: one calm moment, then Done back to Home. The
/// illustration fades and grows in; the text and Done follow it.
class _AllCaughtUp extends StatelessWidget {
  const _AllCaughtUp();

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    final still = MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder<double>(
      key: const Key('check-done'),
      tween: Tween(begin: still ? 1 : 0, end: 1),
      duration: still ? Duration.zero : AppMotion.slow3 + AppMotion.fast3,
      // Starts as the last card clears the middle of the screen.
      curve: const Interval(0.2, 1, curve: AppMotion.enterExpressive),
      child: const Illustration(BoLuiIllustration.allCaughtUp, size: 200),
      builder: (context, v, illustration) {
        // The text trails the illustration a little.
        final text = Curves.easeOut.transform(((v - 0.2) / 0.8).clamp(0, 1));
        return Column(
          children: [
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.s32,
                    vertical: AppSpace.s40,
                  ),
                  child: Column(
                    children: [
                      Opacity(
                        opacity: v,
                        child: Transform.scale(
                          scale: 0.9 + 0.1 * v,
                          child: illustration,
                        ),
                      ),
                      const SizedBox(height: AppSpace.s24),
                      Opacity(
                        opacity: text,
                        child: Transform.translate(
                          offset: Offset(0, AppSpace.s8 * (1 - text)),
                          child: Column(
                            children: [
                              Text(
                                l.allCaughtUp,
                                textAlign: TextAlign.center,
                                style: AppText.title1.copyWith(color: c.fg),
                              ),
                              const SizedBox(height: AppSpace.s8),
                              Text(
                                l.allCaughtUpBody,
                                textAlign: TextAlign.center,
                                style: AppText.body.copyWith(color: c.fgMuted),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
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
              child: Opacity(
                opacity: text,
                child: PrimaryButton(
                  key: const Key('back-home'),
                  label: l.done,
                  onPressed: () => context.go(Routes.home),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
