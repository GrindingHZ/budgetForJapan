import 'dart:async';

import '../../../../core/config/constants.dart';
import '../../../../core/utils/clock.dart';
import '../../../capture/domain/rules/counterparty_class.dart';
import '../../../categories/domain/entities/category.dart';
import '../../../categories/domain/repositories/category_repository.dart';
import '../../../payments/domain/repositories/payment_repository.dart';
import '../../domain/entities/suggestion_inputs.dart';
import '../../domain/repositories/suggestion_repositories.dart';
import '../../domain/rules/suggestion_engine.dart';
import '../../domain/suggestion_provider.dart';

/// The [SuggestionProvider] of the app: [SuggestionEngine] over live data
/// (5.2). Each card's stream emits as soon as the local sources are read
/// (memory, categories, most used, cached crowd answer), so a card never
/// waits for the network (BR-SUG-02). When a lookup stores a late answer, the
/// cache stream emits and the card gets its chips; when the AI reading comes
/// back, the card's request changes and the stream starts again. A category
/// the user already tapped is the card's own choice (source 1) and never moves.
///
/// Watching a business card also asks [SuggestionLookups] for its key (the
/// cards that are visible, TR-SUG-03); requests of one frame are batched.
class EngineSuggestionProvider implements SuggestionProvider {
  EngineSuggestionProvider({
    required SuggestionMemorySource memory,
    required SuggestionCacheStore cache,
    required CategoryRepository categories,
    required PaymentRepository payments,
    required Clock clock,
    SuggestionLookups? lookups,
  }) : _memory = memory,
       _cache = cache,
       _categories = categories,
       _payments = payments,
       _clock = clock,
       _lookups = lookups;

  final SuggestionMemorySource _memory;
  final SuggestionCacheStore _cache;
  final CategoryRepository _categories;
  final PaymentRepository _payments;
  final Clock _clock;
  final SuggestionLookups? _lookups;

  final List<LookupCandidate> _toLookUp = [];
  bool _lookupScheduled = false;

  void _scheduleLookup(SuggestionRequest r) {
    final lookups = _lookups;
    if (lookups == null ||
        r.counterpartyKey.isEmpty ||
        r.counterpartyClass != CounterpartyClass.business) {
      return;
    }
    _toLookUp.add(
      LookupCandidate(
        key: r.counterpartyKey,
        type: r.type,
        counterpartyClass: r.counterpartyClass,
      ),
    );
    if (_lookupScheduled) return;
    _lookupScheduled = true;
    scheduleMicrotask(() {
      _lookupScheduled = false;
      final visible = List<LookupCandidate>.of(_toLookUp);
      _toLookUp.clear();
      unawaited(lookups.refresh(visible: visible));
    });
  }

  @override
  Stream<CardSuggestion> watch(SuggestionRequest request) {
    _scheduleLookup(request);
    final nowMs = _clock.nowMs();
    final business = request.counterpartyClass == CounterpartyClass.business;
    final memory = _memory.watch(
      request.counterpartyKey,
      request.type,
      nowMs - AppConstants.memoryWindow.inMilliseconds,
    );
    final answer = business && request.counterpartyKey.isNotEmpty
        ? _cache.watch(
            request.counterpartyKey,
            request.type,
            nowMs - AppConstants.localSuggestionCache.inMilliseconds,
          )
        : Stream<LookupAnswer?>.value(null);
    final mostUsed = _payments.watchMostUsedCategoryIds(
      request.type,
      AppConstants.maxChips + 1,
    );
    return combineLatest4<
          List<MemoryRow>,
          LookupAnswer?,
          List<Category>,
          List<String>,
          CardSuggestion
        >(
          memory,
          answer,
          _categories.watchAll(),
          mostUsed,
          (rows, cached, categories, used) => SuggestionEngine.suggest(
            SuggestionInput(
              type: request.type,
              counterpartyClass: request.counterpartyClass,
              cardCategoryId: request.cardCategoryId,
              memory: rows,
              crowd: cached?.crowd,
              ai: request.ai,
              categories: categories,
              mostUsed: used,
              ruleHint: request.categoryHint,
            ),
          ),
        )
        .distinct();
  }
}

/// Emits [combine] of the latest values once each stream has emitted, and
/// again on every later value. Errors of a source pass through.
Stream<T> combineLatest4<A, B, C, D, T>(
  Stream<A> a,
  Stream<B> b,
  Stream<C> c,
  Stream<D> d,
  T Function(A a, B b, C c, D d) combine,
) {
  late StreamController<T> controller;
  final subs = <StreamSubscription<Object?>>[];
  final values = List<Object?>.filled(4, null);
  final has = List<bool>.filled(4, false);
  var done = 0;

  void emit() {
    if (has.every((x) => x)) {
      controller.add(
        combine(values[0] as A, values[1] as B, values[2] as C, values[3] as D),
      );
    }
  }

  void listen<X>(int i, Stream<X> s) {
    subs.add(
      s.listen(
        (v) {
          values[i] = v;
          has[i] = true;
          emit();
        },
        onError: controller.addError,
        onDone: () {
          if (++done == 4) controller.close();
        },
      ),
    );
  }

  controller = StreamController<T>(
    onListen: () {
      listen(0, a);
      listen(1, b);
      listen(2, c);
      listen(3, d);
    },
    onPause: () {
      for (final s in subs) {
        s.pause();
      }
    },
    onResume: () {
      for (final s in subs) {
        s.resume();
      }
    },
    onCancel: () async {
      for (final s in subs) {
        await s.cancel();
      }
    },
  );
  return controller.stream;
}
