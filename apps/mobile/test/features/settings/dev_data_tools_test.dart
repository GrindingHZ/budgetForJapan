import 'dart:async';
import 'dart:math';

import 'package:bolui/core/di/ai_reading.dart';
import 'package:bolui/core/di/dev_tools.dart';
import 'package:bolui/core/di/providers.dart';
import 'package:bolui/core/di/repositories.dart';
import 'package:bolui/core/di/session.dart';
import 'package:bolui/core/error/failure.dart';
import 'package:bolui/core/utils/periods.dart';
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

class _FakeGenerate implements GenerateInsights {
  final gate = Completer<int>();
  List<YearMonth>? months;
  void Function(InsightsProgress)? progress;

  @override
  Future<int> call(
    List<YearMonth> months, {
    void Function(InsightsProgress p)? onProgress,
  }) {
    this.months = months;
    progress = onProgress;
    onProgress?.call(const InsightsProgress.syncing());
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
    final insights = _FakeGenerate();
    await app.pumpRouter(
      tester,
      location: '/settings/developer',
      extra: [
        fillSampleYearProvider.overrideWithValue(fake),
        generateInsightsProvider.overrideWithValue(insights),
      ],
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
    await tester.pump();
    // Then the insights of each month of the range, one by one.
    expect(find.text('Syncing payments…'), findsOneWidget);
    expect(insights.months!.map((m) => '$m'), [
      '2026-08',
      '2026-09',
      '2026-10',
      '2026-11',
    ]);
    insights.progress!(const InsightsProgress.writing(3, 4));
    await tester.pump();
    expect(find.text('Generating insights 3/4…'), findsOneWidget);
    expect(find.byKey(const Key('blocking-progress-bar')), findsOneWidget);

    insights.gate.complete(4);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('blocking-progress-bar')), findsNothing);
    expect(
      find.text('1,380 payments added, 4 insights written'),
      findsOneWidget,
    );
    expect(fake.range, SampleRange.threeMonths);
  });

  appTest('Fill: an insight failure is a toast with the reason; the '
      'payments stay', (tester, app) async {
    await _existingUser(app);
    final fake = _FakeFill();
    final insights = _FakeGenerate();
    await app.pumpRouter(
      tester,
      location: '/settings/developer',
      extra: [
        fillSampleYearProvider.overrideWithValue(fake),
        generateInsightsProvider.overrideWithValue(insights),
      ],
    );
    await tester.pumpAndSettle();
    await _open(tester, const Key('dev-fill'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('dev-fill-year')));
    await tester.pump(const Duration(milliseconds: 300));
    fake.gate.complete(const FillResult(added: 2400, synced: true));
    await tester.pump();
    expect(insights.months, hasLength(11));
    insights.gate.completeError(
      const ApiFailure('AI_UNAVAILABLE', statusCode: 503),
    );
    await tester.pumpAndSettle();
    expect(
      find.text(
        '2,400 payments added, but insights stopped: The AI could not write '
        'the summary. Try again later.',
      ),
      findsOneWidget,
    );
  });

  appTest('Fill signed out: no insights, and a message saying so', (
    tester,
    app,
  ) async {
    await _existingUser(app);
    final fake = _FakeFill();
    final insights = _FakeGenerate();
    await app.pumpRouter(
      tester,
      location: '/settings/developer',
      extra: [
        fillSampleYearProvider.overrideWithValue(fake),
        generateInsightsProvider.overrideWithValue(insights),
        onlineFeaturesEnabledProvider.overrideWithValue(false),
      ],
    );
    await tester.pumpAndSettle();
    await _open(tester, const Key('dev-fill'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('dev-fill-month')));
    await tester.pump(const Duration(milliseconds: 300));
    fake.gate.complete(const FillResult(added: 200, synced: false));
    await tester.pumpAndSettle();
    expect(insights.months, isNull);
    expect(
      find.text('200 payments added. Sign in to sync them and get insights.'),
      findsOneWidget,
    );
  });

  appTest('Generate insights: last month and this month, with progress, '
      'then a toast', (tester, app) async {
    await _existingUser(app);
    final insights = _FakeGenerate();
    await app.pumpRouter(
      tester,
      location: '/settings/developer',
      extra: [
        generateInsightsProvider.overrideWithValue(insights),
        onlineFeaturesEnabledProvider.overrideWithValue(true),
      ],
    );
    await tester.pumpAndSettle();
    await _open(tester, const Key('dev-insights'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('AI insights'), findsOneWidget);
    expect(insights.months!.map((m) => '$m'), ['2026-10', '2026-11']);
    insights.progress!(const InsightsProgress.writing(1, 2));
    await tester.pump();
    expect(find.text('Generating insights 1/2…'), findsOneWidget);
    insights.gate.complete(2);
    await tester.pumpAndSettle();
    expect(find.text('2 insights written'), findsOneWidget);
  });

  appTest('Generate insights: the hourly limit says why', (tester, app) async {
    await _existingUser(app);
    final insights = _FakeGenerate();
    await app.pumpRouter(
      tester,
      location: '/settings/developer',
      extra: [
        generateInsightsProvider.overrideWithValue(insights),
        onlineFeaturesEnabledProvider.overrideWithValue(true),
      ],
    );
    await tester.pumpAndSettle();
    await _open(tester, const Key('dev-insights'));
    await tester.pump(const Duration(milliseconds: 300));
    insights.gate.completeError(
      const ApiFailure('RATE_LIMITED', statusCode: 429),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('Insights can be generated 15 times an hour. Try again later.'),
      findsOneWidget,
    );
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

  appTest('Generate insights signed out: a message, nothing runs', (
    tester,
    app,
  ) async {
    await _existingUser(app);
    final insights = _FakeGenerate();
    await app.pumpRouter(
      tester,
      location: '/settings/developer',
      extra: [
        generateInsightsProvider.overrideWithValue(insights),
        onlineFeaturesEnabledProvider.overrideWithValue(false),
      ],
    );
    await tester.pumpAndSettle();
    await _open(tester, const Key('dev-insights'));
    await tester.pumpAndSettle();
    expect(find.text('Sign in to generate insights.'), findsOneWidget);
    expect(insights.months, isNull);
  });
}
