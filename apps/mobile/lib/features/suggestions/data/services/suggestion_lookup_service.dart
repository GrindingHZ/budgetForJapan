import 'dart:async';

import '../../../../core/config/constants.dart';
import '../../../../core/utils/clock.dart';
import '../../../capture/domain/repositories/my_accounts_repository.dart';
import '../../../capture/domain/rules/counterparty_class.dart';
import '../../domain/entities/suggestion_inputs.dart';
import '../../domain/repositories/suggestion_repositories.dart';

/// Asks the server for crowd and AI answers (TR-SUG-03): drains
/// suggestion_lookup_queue plus the business keys of the visible cards that
/// have no answer from the last 7 days, in batches of at most 50, and stores
/// the answers in suggestion_cache. The cards' suggestion streams read the
/// cache, so late answers show as soon as they are stored (BR-SUG-02).
///
/// Only business keys ever leave the phone (BR-KEY-03), and only when the
/// user is signed in and online (BR-AIG-01). A failed request keeps the queue.
class SuggestionLookupService implements SuggestionLookups {
  SuggestionLookupService({
    required SuggestionCacheStore cache,
    required SuggestionLookupApi? api,
    required LookupGate gate,
    required Clock clock,
    CounterpartyOverrideRepository? overrides,
  }) : _cache = cache,
       _api = api,
       _gate = gate,
       _clock = clock,
       _overrides = overrides;

  final SuggestionCacheStore _cache;
  final SuggestionLookupApi? _api;
  final LookupGate _gate;
  final Clock _clock;
  final CounterpartyOverrideRepository? _overrides;

  Future<void>? _running;
  final List<LookupCandidate> _waiting = [];

  /// Visible cards seen while the gate was closed (signed out, offline, or
  /// the session still loading). [retryDeferred] asks for them later.
  final Map<LookupItem, LookupCandidate> _deferred = {};
  static const _deferredMax = 200;

  /// The gate opened (signed in, back online): ask for the deferred cards.
  Future<void> retryDeferred() {
    final visible = _deferred.values.toList();
    _deferred.clear();
    return refresh(visible: visible);
  }

  @override
  Future<void> onResume() async {
    try {
      if ((await _cache.queued()).isEmpty) return;
    } catch (_) {
      return;
    }
    await refresh();
  }

  @override
  Future<void> refresh({Iterable<LookupCandidate> visible = const []}) async {
    _waiting.addAll(visible);
    // One run at a time; a call during a run is picked up right after it.
    while (_running != null) {
      await _running;
    }
    final batch = List<LookupCandidate>.of(_waiting);
    _waiting.clear();
    final run = _run(batch);
    _running = run;
    try {
      await run;
    } finally {
      _running = null;
    }
  }

  Future<void> _run(List<LookupCandidate> visible) async {
    final api = _api;
    if (api == null) return;
    try {
      if (!await _gate.allowed()) {
        for (final v in visible) {
          if (_deferred.length >= _deferredMax) break;
          _deferred[LookupItem(v.key, v.type)] = v;
        }
        return;
      }
      final overrides = await _overrides?.all() ?? const {};
      CounterpartyClass classOf(String key, CounterpartyClass own) =>
          overrides[key] ?? own;

      final queued = await _cache.queued();
      final items = <LookupItem>{};
      final notBusiness = <LookupItem>[];
      for (final q in queued) {
        // The user may have said "This is a person" since the key was queued.
        if (q.key.isEmpty ||
            classOf(q.key, CounterpartyClass.business) !=
                CounterpartyClass.business) {
          notBusiness.add(q);
        } else {
          items.add(q);
        }
      }
      for (final v in visible) {
        if (v.key.isEmpty) continue;
        // BR-KEY-03: person and unknown counterparties never leave the phone.
        if (classOf(v.key, v.counterpartyClass) != CounterpartyClass.business) {
          continue;
        }
        items.add(LookupItem(v.key, v.type));
      }
      if (notBusiness.isNotEmpty) await _cache.dequeue(notBusiness);
      if (items.isEmpty) return;

      final freshSince =
          _clock.nowMs() - AppConstants.localSuggestionCache.inMilliseconds;
      final fresh = await _cache.fresh(items, freshSince);
      if (fresh.isNotEmpty) await _cache.dequeue(fresh);
      final ask = [
        for (final i in items)
          if (!fresh.contains(i)) i,
      ];
      for (
        var start = 0;
        start < ask.length;
        start += AppConstants.lookupBatchSize
      ) {
        final end = (start + AppConstants.lookupBatchSize).clamp(0, ask.length);
        final chunk = ask.sublist(start, end);
        final answers = await api.lookup(chunk);
        final sent = chunk.toSet();
        // TC-SUG-15: an answer for a key that was not sent is dropped.
        await _cache.store(chunk, [
          for (final a in answers)
            if (sent.contains(LookupItem(a.key, a.type))) a,
        ], _clock.nowMs());
      }
    } catch (_) {
      // Offline, server error or a bad body: the queue stays for the next try.
    }
  }
}
