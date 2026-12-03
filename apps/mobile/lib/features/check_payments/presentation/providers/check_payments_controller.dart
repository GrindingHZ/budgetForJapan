import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/providers.dart';
import '../../../../core/di/repositories.dart';
import '../../../../core/utils/app_names.dart';
import '../../../../core/utils/money.dart';
import '../../../capture/domain/entities/waiting_payment.dart';
import '../../../payments/domain/entities/payment_type.dart';
import '../../../suggestions/domain/suggestion_provider.dart';
import '../../domain/check_rules.dart' as rules;
import '../../domain/payment_checks.dart';

/// One card on the swipe screen.
class CheckCardView {
  const CheckCardView({
    required this.payment,
    required this.appName,
    required this.suggestion,
  });

  final WaitingPayment payment;
  final String appName;
  final CardSuggestion suggestion;

  /// The category to save: the card's own, else the picked suggestion.
  String? get pickedCategoryId =>
      payment.categoryId ?? suggestion.pickedCategoryId;

  /// BR-CHK-05.
  bool get sure => rules.isSure(
    payment,
    pickedCategoryId: pickedCategoryId,
    aiPicked:
        payment.categoryId == null &&
        suggestion.pickedSource == PickedSource.ai,
  );

  /// BR-CHK-04.
  bool get canSave => rules.canSave(payment);
}

class CheckState {
  const CheckState({this.cards, this.handled = 0});

  /// Waiting cards, oldest first. Null until the first read.
  final List<CheckCardView>? cards;

  /// Cards swiped on this visit, for the "N of M" counter.
  final int handled;

  /// BR-CHK-06.
  bool get canSaveAll =>
      cards != null && rules.canSaveAll([for (final c in cards!) c.sure]);
}

/// The state of Check payments (Koban CheckPaymentsViewModel on Riverpod).
class CheckPaymentsController extends Notifier<CheckState> {
  late PaymentChecks _checks;
  StreamSubscription<List<WaitingPayment>>? _rowsSub;
  final Map<String, (SuggestionRequest, StreamSubscription<CardSuggestion>)>
  _suggestionSubs = {};
  final Map<String, CardSuggestion> _suggestions = {};
  final Map<String, String> _appNames = {};
  List<WaitingPayment>? _rows;

  /// Cards swiped here that the stream still has. They do not show.
  final Set<String> _hiddenNow = {};
  List<String> _heldIds = const [];
  int _handled = 0;

  @override
  CheckState build() {
    _checks = ref.watch(paymentChecksProvider);
    _rowsSub = _checks.watchVisible().listen((rows) {
      _rows = rows;
      final ids = {for (final r in rows) r.id};
      _hiddenNow.retainWhere(ids.contains);
      _syncSuggestions(rows);
      _loadAppNames(rows);
      _emit();
    });
    ref.onDispose(() {
      _rowsSub?.cancel();
      for (final (_, sub) in _suggestionSubs.values) {
        sub.cancel();
      }
      _suggestionSubs.clear();
      // BR-CHK-02: leaving the screen writes the held swipe.
      _checks.flushHold();
    });
    return const CheckState();
  }

  SuggestionRequest _requestOf(WaitingPayment p) => SuggestionRequest(
    counterpartyKey: p.counterpartyKey,
    type: p.type,
    counterpartyClass: p.counterpartyClass,
    cardCategoryId: p.categoryId,
    categoryHint: p.categoryHint,
    ai: rules.aiGuessOf(p),
  );

  void _syncSuggestions(List<WaitingPayment> rows) {
    final provider = ref.read(suggestionProviderProvider);
    final live = <String>{};
    for (final p in rows) {
      live.add(p.id);
      final request = _requestOf(p);
      final existing = _suggestionSubs[p.id];
      if (existing != null && existing.$1 == request) continue;
      existing?.$2.cancel();
      _suggestionSubs[p.id] = (
        request,
        provider.watch(request).listen((s) {
          _suggestions[p.id] = s;
          _emit();
        }, onError: (Object _) {}),
      );
    }
    for (final id in _suggestionSubs.keys.toList()) {
      if (!live.contains(id)) {
        _suggestionSubs.remove(id)!.$2.cancel();
        _suggestions.remove(id);
      }
    }
  }

  Future<void> _loadAppNames(List<WaitingPayment> rows) async {
    final missing = {
      for (final p in rows)
        if (!_appNames.containsKey(p.sourcePackage)) p.sourcePackage,
    };
    if (missing.isEmpty) return;
    for (final p in missing) {
      _appNames[p] = appNameOf(p);
    }
    try {
      final labels = await ref.read(deviceControlProvider).appLabels(missing);
      if (!ref.mounted) return;
      for (final p in missing) {
        _appNames[p] = appNameOf(p, labels);
      }
      _emit();
    } catch (_) {
      // The known names stand in.
    }
  }

  void _emit() {
    final rows = _rows;
    if (rows == null) return;
    state = CheckState(
      handled: _handled,
      cards: [
        for (final p in rows)
          if (!_hiddenNow.contains(p.id))
            CheckCardView(
              payment: p,
              appName: _appNames[p.sourcePackage] ?? appNameOf(p.sourcePackage),
              suggestion: _suggestions[p.id] ?? CardSuggestion.empty,
            ),
      ],
    );
  }

  CheckCardView? _card(String id) =>
      state.cards?.where((c) => c.payment.id == id).firstOrNull;

  /// The words of the Undo snack bar for one card.
  static String describe(WaitingPayment p) {
    final name = p.merchant?.trim() ?? '';
    return name.isEmpty ? Money.rm(p.amount) : name;
  }

  /// Holds the save ([save] true) or the drop of card [id] for the Undo window.
  /// Returns the card's description for the snack bar, or null when nothing
  /// was held (the card is gone, or it cannot be saved yet: BR-CHK-04).
  String? swipe(String id, {required bool save}) {
    final card = _card(id);
    if (card == null) return null;
    if (save && !card.canSave) return null;
    _hold([id], save, {id: card.pickedCategoryId});
    return describe(card.payment);
  }

  /// Save all: every waiting card as one hold with one Undo (BR-CHK-06).
  /// Returns the number of cards, 0 when Save all is not allowed.
  int saveAll() {
    final cards = state.cards ?? const <CheckCardView>[];
    if (!state.canSaveAll) return 0;
    _hold(
      [for (final c in cards) c.payment.id],
      true,
      {for (final c in cards) c.payment.id: c.pickedCategoryId},
    );
    return cards.length;
  }

  void _hold(List<String> ids, bool save, Map<String, String?> categories) {
    _heldIds = ids;
    _hiddenNow.addAll(ids);
    _handled += ids.length;
    _checks.holdAll(ids, save: save, categories: categories);
    _emit();
  }

  /// Undo inside the window brings the cards back and writes nothing.
  bool undo() {
    final ids = _heldIds;
    _heldIds = const [];
    if (ids.isEmpty || !_checks.undo()) return false;
    _hiddenNow.removeAll(ids);
    _handled = (_handled - ids.length).clamp(0, _handled);
    _emit();
    return true;
  }

  /// Writes the held swipe now (app to background, BR-CHK-02).
  void flushHold() {
    _heldIds = const [];
    _checks.flushHold();
  }

  /// Writes an edit of a card (BR-CHK-03).
  Future<void> edit(WaitingPayment p) => _checks.update(p);

  Future<void> pickCategory(String id, String? categoryId) async {
    final card = _card(id);
    if (card == null) return;
    await edit(card.payment.copyWith(categoryId: categoryId));
  }

  /// Picking a type also clears "direction unclear" (BR-CHK-04).
  Future<void> setType(String id, PaymentType type) async {
    final card = _card(id);
    if (card == null) return;
    final p = card.payment;
    if (p.type == type && !p.directionUnclear) return;
    // A category is for one type only (BR-CAT-01): a new type drops it.
    await edit(
      p.copyWith(
        type: type,
        directionUnclear: false,
        categoryId: p.type == type ? p.categoryId : null,
      ),
    );
  }

  Future<void> setOwnTransfer(String id, bool value) async {
    final card = _card(id);
    if (card == null) return;
    await edit(card.payment.copyWith(ownTransfer: value));
  }

  /// BR-OWN-02: add the card's counterparty to My accounts.
  Future<bool> addToMyAccounts(String name) async =>
      await ref.read(myAccountsRepositoryProvider).add(name) != null;
}

final checkPaymentsControllerProvider =
    NotifierProvider.autoDispose<CheckPaymentsController, CheckState>(
      CheckPaymentsController.new,
    );

/// The commit results, for the "Already saved" message (TC-CHK-06).
final confirmResultsProvider = StreamProvider.autoDispose<ConfirmResult>(
  (ref) => ref.watch(paymentChecksProvider).results,
);
