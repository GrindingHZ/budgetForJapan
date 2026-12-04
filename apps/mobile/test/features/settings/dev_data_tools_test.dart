import 'dart:async';
import 'dart:math';

import 'package:bolui/core/di/ai_reading.dart';
import 'package:bolui/core/di/dev_tools.dart';
import 'package:bolui/core/di/providers.dart';
import 'package:bolui/core/di/repositories.dart';
import 'package:bolui/core/di/session.dart';
import 'package:bolui/core/error/failure.dart';
import 'package:bolui/features/capture/data/services/payment_apps.dart';
import 'package:bolui/features/onboarding/domain/onboarding_rules.dart';
import 'package:bolui/features/settings/domain/dev_tools/dev_tools.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/harness.dart';
import '../../support/test_db.dart';

class _FakeWaiting implements AddWaitingPayments {
  final gate = Completer<int>();

  @override
  Future<int> call() => gate.future;
}

class _FakeReset implements ResetAllData {
  final gate = Completer<void>();
  void Function(ResetStep)? step;

  @override
  Future<void> call({void Function(ResetStep step)? onStep}) {
    step = onStep;
    onStep?.call(ResetStep.server);
    return gate.future;
  }
}

class _FakeFill implements FillSampleYear {
  _FakeFill({this.already = false});

  final bool already;
  final gate = Completer<FillResult>();
  void Function(FillProgress)? progress;
  var calls = 0;
  SampleRange? range;

  @override
  int get batchSize => 200;

  @override
  Future<bool> exists() async => already;

  @override
  Future<FillResult> call({
    SampleRange range = SampleRange.year,
    void Function(FillProgress p)? onProgress,
  }) {
    calls++;
    this.range = range;
    if (already) return Future.error(const SampleYearExists());
    progress = onProgress;
    onProgress?.call(const FillProgress.adding(0, 1380));
    return gate.future;
  }
}

Future<void> _existingUser(TestApp app) async {
  await app.prefs.setBool(OnboardingKeys.done, true);
  await app.prefs.setBool(PaymentApps.chosenKey, true);
}

Future<void> _open(WidgetTester tester, Key key) async {
  await tester.scrollUntilVisible(
    find.byKey(key),
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.tap(find.byKey(key));
}

Finder _inButton(Key key, Finder f) =>
    find.descendant(of: find.byKey(key), matching: f);

void main() {
  appTest('Developer options lists the three data tools', (tester, app) async {
    await _existingUser(app);
    await app.pumpRouter(tester, location: '/settings/developer');
    await tester.pumpAndSettle();
    for (final t in [
      'Add 3–5 waiting payments',
      'Fill with sample data',
      'Delete all data',
    ]) {
      await tester.scrollUntilVisible(
        find.text(t),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text(t), findsOneWidget);
    }
  });

  appTest(
    'waiting payments: a spinner on the row while it runs, then a toast',
    (tester, app) async {
      await _existingUser(app);
      final fake = _FakeWaiting();
      await app.pumpRouter(
        tester,
        location: '/settings/developer',
        extra: [addWaitingPaymentsProvider.overrideWithValue(fake)],
      );
      await tester.pumpAndSettle();
      await _open(tester, const Key('dev-waiting'));
      await tester.pump();
      expect(find.byKey(const Key('dev-waiting-spinner')), findsOneWidget);
      // A second tap while it runs does nothing.
      await tester.tap(find.byKey(const Key('dev-waiting')));
      fake.gate.complete(4);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('dev-waiting-spinner')), findsNothing);
      expect(find.text('4 payments to check'), findsOneWidget);
    },
  );

  appTest('waiting payments go through capture and the island counts them', (
    tester,
    app,
  ) async {
    await _existingUser(app);
    final router = await app.pumpRouter(
      tester,
      extra: [
        addWaitingPaymentsProvider.overrideWith(
          (ref) => AddWaitingPayments(
            pending: ref.watch(pendingPaymentRepositoryProvider),
            myAccounts: ref.watch(myAccountsRepositoryProvider),
            overrides: ref.watch(counterpartyOverrideRepositoryProvider),
            signedIn: () async => false,
            readWithAi: () => ref.read(aiReadingDrainProvider).run(),
            clock: ref.watch(clockProvider),
            random: Random(11),
          ),
        ),
      ],
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('nav-status')), findsNothing);
    router.push('/settings/developer');
    await tester.pumpAndSettle();
    await _open(tester, const Key('dev-waiting'));
    await tester.pumpAndSettle();
    final n = await countRows(app.db, 'pending_payments');
    expect(n, inInclusiveRange(3, 5));
    expect(find.text('$n payments to check'), findsOneWidget);

    // The toast goes; back on Home the island keeps the count.
    await tester.pump(const Duration(seconds: 5));
    router.pop();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('nav-status')), findsOneWidget);
    expect(find.text('$n payments to check'), findsOneWidget);
  });

  appTest('Delete all data: the pill spins, the progress screen shows each '
      'step, then a toast and Home', (tester, app) async {
    await _existingUser(app);
    final fake = _FakeReset();
    final router = await app.pumpRouter(
      tester,
      location: '/settings/developer',
      extra: [
        resetAllDataProvider.overrideWithValue(fake),
        onlineFeaturesEnabledProvider.overrideWithValue(true),
      ],
    );
    await tester.pumpAndSettle();
    await _open(tester, const Key('dev-reset'));
    await tester.pumpAndSettle();
    expect(find.text('Delete all data?'), findsOneWidget);
    expect(
      find.textContaining('profile photo, friends, groups'),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('dev-reset-confirm')));
    await tester.pump();
    expect(
      _inButton(
        const Key('dev-reset-confirm'),
        find.byType(CircularProgressIndicator),
      ),
      findsOneWidget,
    );
    // The pill says what it is doing, not just a spinner.
    expect(
      _inButton(const Key('dev-reset-confirm'), find.text('Deleting…')),
      findsOneWidget,
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('blocking-progress-spinner')), findsOneWidget);
    expect(find.text('Deleting your data'), findsOneWidget);
    expect(find.text('Deleting from the server'), findsOneWidget);

    fake.step!(ResetStep.phone);
    await tester.pump();
    expect(find.text('Clearing this phone'), findsOneWidget);
    fake.step!(ResetStep.sync);
    await tester.pump();
    expect(find.text('Syncing'), findsOneWidget);
    // Back does nothing while it runs.
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.byKey(const Key('blocking-progress-spinner')), findsOneWidget);

    fake.gate.complete();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('blocking-progress-spinner')), findsNothing);
    expect(find.text('Delete all data?'), findsNothing);
    expect(find.text('All data deleted'), findsOneWidget);
    expect(router.state.uri.toString(), '/home');
  });

  appTest('Delete all data: a server error shows as a toast and nothing goes', (
    tester,
    app,
  ) async {
    await _existingUser(app);
    final fake = _FakeReset();
    final router = await app.pumpRouter(
      tester,
      location: '/settings/developer',
      extra: [
        resetAllDataProvider.overrideWithValue(fake),
        onlineFeaturesEnabledProvider.overrideWithValue(true),
      ],
    );
    await tester.pumpAndSettle();
    await _open(tester, const Key('dev-reset'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('dev-reset-confirm')));
    await tester.pump(const Duration(milliseconds: 300));
    fake.gate.completeError(const NetworkFailure('offline'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('blocking-progress-spinner')), findsNothing);
    expect(find.text('Delete all data?'), findsNothing);
    expect(find.text('All data deleted'), findsNothing);
    expect(router.state.uri.toString(), '/settings/developer');
    expect(find.byKey(const Key('dev-reset')), findsOneWidget);
  });

  appTest('Fill: pick a range, then a bar with the count while adding, '
      'then syncing, then a toast', (tester, app) async {
    await _existingUser(app);
    final fake = _FakeFill();
    await app.pumpRouter(
      tester,
      location: '/settings/developer',
      extra: [fillSampleYearProvider.overrideWithValue(fake)],
    );
    await tester.pumpAndSettle();
    await _open(tester, const Key('dev-fill'));
    await tester.pumpAndSettle();
    // 30 Nov 2026 in the harness.
    expect(find.text('Whole 2026'), findsOneWidget);
    expect(find.text('1 Jan – Now'), findsOneWidget);
    expect(find.text('Last 3 months'), findsOneWidget);
    expect(find.text('30 Aug – Now'), findsOneWidget);
    expect(find.text('Last month'), findsOneWidget);
    expect(find.text('30 Oct – Now'), findsOneWidget);
    await tester.tap(find.byKey(const Key('dev-fill-threeMonths')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Adding sample payments'), findsOneWidget);
    expect(find.byKey(const Key('blocking-progress-bar')), findsOneWidget);
    expect(find.text('Adding payments… 0 of 1,380'), findsOneWidget);

    fake.progress!(const FillProgress.adding(420, 1380));
    await tester.pump();
    expect(find.text('Adding payments… 420 of 1,380'), findsOneWidget);
    fake.progress!(const FillProgress.syncing(600, 1380));
    await tester.pump();
    expect(find.text('Syncing… 600 of 1,380'), findsOneWidget);

    fake.gate.complete(const FillResult(added: 1380, synced: true));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('blocking-progress-bar')), findsNothing);
    expect(find.text('1,380 payments added'), findsOneWidget);
    expect(fake.range, SampleRange.threeMonths);
  });

  appTest('Fill says so when the range already has its sample data', (
    tester,
    app,
  ) async {
    await _existingUser(app);
    final fake = _FakeFill(already: true);
    await app.pumpRouter(
      tester,
      location: '/settings/developer',
      extra: [fillSampleYearProvider.overrideWithValue(fake)],
    );
    await tester.pumpAndSettle();
    await _open(tester, const Key('dev-fill'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('dev-fill-month')));
    await tester.pumpAndSettle();
    expect(
      find.text('This range already has its sample data.'),
      findsOneWidget,
    );
    expect(fake.range, SampleRange.month);
  });
}
