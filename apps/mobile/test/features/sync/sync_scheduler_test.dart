import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/error/failure.dart';
import 'package:bolui/core/utils/clock.dart';
import 'package:bolui/features/sync/domain/entities/sync_models.dart';
import 'package:bolui/features/sync/domain/rules/sync_rules.dart';
import 'package:bolui/features/sync/domain/usecases/sync_engine.dart';
import 'package:bolui/features/sync/domain/usecases/sync_scheduler.dart';

void main() {
  test('TR-SYN-02 backoff: 30 s, 1, 2, 4, 8, 15 min, then 15 min (cap)', () {
    expect(
      [for (var i = 1; i <= 8; i++) SyncRules.backoffFor(i)],
      const [
        Duration(seconds: 30),
        Duration(minutes: 1),
        Duration(minutes: 2),
        Duration(minutes: 4),
        Duration(minutes: 8),
        Duration(minutes: 15),
        Duration(minutes: 15),
        Duration(minutes: 15),
      ],
    );
  });

  test('TR-SYN-03 keepLocal only for a dirty local copy that is not older', () {
    bool keep(bool dirty, int local, int server) => SyncRules.keepLocal(
      localExists: true,
      localDirty: dirty,
      localUpdatedAtMs: local,
      serverUpdatedAtMs: server,
    );
    expect(keep(true, 2, 1), isTrue);
    expect(keep(true, 1, 1), isTrue);
    expect(keep(true, 1, 2), isFalse);
    expect(keep(false, 2, 1), isFalse);
  });

  group('SyncScheduler', () {
    late List<DateTime> runs;
    late List<SyncOutcome> outcomes;

    SyncScheduler make(FakeAsync fa) {
      final clock = FixedClock(DateTime.utc(2026, 11, 30));
      return SyncScheduler(
        clock: clock,
        run: () async {
          runs.add(fa.getClock(DateTime.utc(2026, 11, 30)).now());
          final o = outcomes.isEmpty ? SyncOutcome.ok : outcomes.removeAt(0);
          return SyncReport(
            o,
            failure: o == SyncOutcome.retryLater
                ? const NetworkFailure('offline')
                : null,
          );
        },
      );
    }

    setUp(() {
      runs = [];
      outcomes = [];
    });

    test('TR-SYN-04 saves are debounced 3 s into one run', () {
      fakeAsync((fa) {
        final s = make(fa)..start();
        fa.flushMicrotasks();
        expect(runs, hasLength(1)); // the start run
        s.requestSoon();
        fa.elapse(const Duration(seconds: 2));
        s.requestSoon();
        fa.elapse(const Duration(seconds: 2));
        s.requestSoon();
        fa.elapse(const Duration(milliseconds: 2900));
        expect(runs, hasLength(1));
        fa.elapse(const Duration(milliseconds: 200));
        expect(runs, hasLength(2));
        s.dispose();
      });
    });

    test(
      'TR-SYN-02 network failures retry with the backoff and reset on success',
      () {
        fakeAsync((fa) {
          outcomes = List.filled(7, SyncOutcome.retryLater, growable: true);
          final s = make(fa)..start();
          fa.flushMicrotasks();
          expect(s.state.phase, SyncPhase.waitingToRetry);
          expect(s.state.lastErrorCode, 'NETWORK');
          final waits = <Duration>[];
          var last = runs.length;
          var elapsed = Duration.zero;
          while (waits.length < 6) {
            fa.elapse(const Duration(seconds: 10));
            elapsed += const Duration(seconds: 10);
            if (runs.length > last) {
              waits.add(elapsed);
              elapsed = Duration.zero;
              last = runs.length;
            }
          }
          expect(waits, const [
            Duration(seconds: 30),
            Duration(minutes: 1),
            Duration(minutes: 2),
            Duration(minutes: 4),
            Duration(minutes: 8),
            Duration(minutes: 15),
          ]);
          // The 8th run (after the 7th failure) succeeds.
          fa.elapse(const Duration(minutes: 15));
          expect(s.failures, 0);
          expect(s.state.phase, SyncPhase.idle);
          s.dispose();
        });
      },
    );

    test('blocked runs (426, 403) do not retry by themselves', () {
      fakeAsync((fa) {
        outcomes = [SyncOutcome.blocked];
        final s = make(fa)..start();
        fa.flushMicrotasks();
        expect(s.state.phase, SyncPhase.blocked);
        fa.elapse(const Duration(minutes: 14));
        expect(runs, hasLength(1));
        s.dispose();
      });
    });

    test('TR-SYN-04 every 15 min while open; nothing after stop', () {
      fakeAsync((fa) {
        final s = make(fa)..start();
        fa.flushMicrotasks();
        fa.elapse(const Duration(minutes: 15));
        expect(runs, hasLength(2));
        s.stop();
        s.requestSoon();
        s.requestNow();
        fa.elapse(const Duration(minutes: 30));
        expect(runs, hasLength(2));
        s.dispose();
      });
    });
  });
}
