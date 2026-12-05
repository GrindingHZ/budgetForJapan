import '../../../../core/utils/clock.dart';
import '../entities/ai_reading.dart';
import '../repositories/ai_reading_repositories.dart';
import '../repositories/my_accounts_repository.dart';
import '../rules/ai_reading_rules.dart';
import '../rules/name_mask.dart';
import 'template_sync.dart';

enum AiDrainOutcome { nothing, sent, failed, gateClosed }

/// Sends the waiting payments that have no AI reading yet, in batches of
/// [AiReadingRules.batchSize], and stores the answers (BR-AIX-01..06). Runs in
/// the workmanager task after a capture, and in the app on start, resume and
/// sign-in; with nothing due it is one query. Then [TemplateSync] runs
/// (ADR 0025); its failures do not change the outcome. Never throws.
class AiReadingDrain {
  AiReadingDrain({
    required AiReadingStore store,
    required CaptureExtractApi? api,
    required Future<bool> Function() allowed,
    required OwnNamesSource names,
    required Clock clock,
    MyAccountsRepository? myAccounts,
    CounterpartyOverrideRepository? overrides,
    TemplateSync? templates,
    int maxBatches = 5,
  }) : _store = store,
       _api = api,
       _allowed = allowed,
       _names = names,
       _clock = clock,
       _myAccounts = myAccounts,
       _overrides = overrides,
       _templates = templates,
       _maxBatches = maxBatches;

  final AiReadingStore _store;
  final CaptureExtractApi? _api;
  final Future<bool> Function() _allowed;
  final OwnNamesSource _names;
  final Clock _clock;
  final MyAccountsRepository? _myAccounts;
  final CounterpartyOverrideRepository? _overrides;
  final TemplateSync? _templates;
  final int _maxBatches;

  Future<AiDrainOutcome>? _running;

  /// A call during a run waits for that run.
  Future<AiDrainOutcome> run() =>
      _running ??= _run().whenComplete(() => _running = null);

  Future<AiDrainOutcome> _run() async {
    final api = _api;
    if (api == null && _templates == null) return AiDrainOutcome.nothing;
    try {
      // BR-AIX-01: signed in with consent; never anything signed out.
      if (!await _allowed()) return AiDrainOutcome.gateClosed;
    } catch (_) {
      return AiDrainOutcome.failed;
    }
    final outcome = api == null ? AiDrainOutcome.nothing : await _read(api);
    await _templates?.run();
    return outcome;
  }

  Future<AiDrainOutcome> _read(CaptureExtractApi api) async {
    try {
      var outcome = AiDrainOutcome.nothing;
      for (var batch = 0; batch < _maxBatches; batch++) {
        final now = _clock.nowMs();
        final due = await _store.claimDue(
          nowMs: now,
          limit: AiReadingRules.batchSize,
          leaseMs: AiReadingRules.lease.inMilliseconds,
        );
        if (due.isEmpty) break;
        final mask = NameMask(await _names.names());
        final Map<String, AiReading> answers;
        try {
          answers = await api.extract([
            for (final p in due)
              ExtractItem(
                id: p.id,
                app: p.sourcePackage,
                title: p.notificationTitle == null
                    ? null
                    : mask.apply(p.notificationTitle!),
                text: mask.apply(p.rawNotificationText),
                postedAt: DateTime.fromMillisecondsSinceEpoch(
                  p.postTime,
                  isUtc: true,
                ),
                channel: p.channel,
              ),
          ]);
        } catch (_) {
          for (final p in due) {
            await _store.markFailed(p.id, nowMs: now);
          }
          return AiDrainOutcome.failed;
        }
        final overrides = await _overrides?.all() ?? const {};
        final myKeys = await _myAccounts?.keys() ?? const <String>{};
        for (final p in due) {
          final ai = answers[p.id];
          if (ai == null) {
            await _store.markFailed(p.id, nowMs: now);
            outcome = AiDrainOutcome.failed;
            continue;
          }
          await _store.saveReading(
            p.id,
            ai,
            (current) => AiReadingRules.merge(
              current,
              ai,
              overrideFor: (k) => overrides[k],
              myAccountKeys: myKeys,
            ),
            drop: (current) => AiReadingRules.dropsAsNotPayment(current, ai),
            nowMs: now,
          );
          if (outcome == AiDrainOutcome.nothing) outcome = AiDrainOutcome.sent;
        }
        if (due.length < AiReadingRules.batchSize) break;
      }
      return outcome;
    } catch (_) {
      return AiDrainOutcome.failed;
    }
  }
}
