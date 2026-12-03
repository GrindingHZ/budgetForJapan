import 'package:flutter_test/flutter_test.dart';
import 'package:bolui/core/di/session.dart';
import 'package:bolui/features/insights/domain/entities/insight.dart';
import 'package:bolui/features/insights/presentation/providers/insights_providers.dart';

import '../../support/harness.dart';
import 'insights_fakes.dart';

void main() {
  test('a month read again updates its line in the list', () async {
    final app = TestApp();
    addTearDown(app.close);
    final repo = FakeInsightsRepository(
      pages: [
        InsightPage([monthItem('2026-10', 'October 2026')], null),
      ],
      months: {'2026-10': insight()},
    );
    final c = app.container(
      extra: [
        onlineFeaturesEnabledProvider.overrideWithValue(true),
        insightsRepositoryProvider.overrideWithValue(repo),
      ],
    );
    c.listen(insightsListProvider, (_, _) {});
    await c.read(insightsListProvider.future);

    // Written again (regenerated) after the list loaded.
    final later = writtenAt.add(const Duration(hours: 2));
    final again = insight(source: SummarySource.template);
    repo.months['2026-10'] = Insight(
      month: again.month,
      monthLabel: again.monthLabel,
      summary: again.summary,
      summarySource: again.summarySource,
      writtenAt: later,
      changedSinceWritten: false,
      facts: again.facts,
    );
    final sub = c.listen(insightProvider('2026-10'), (_, _) {});
    await c.read(insightProvider('2026-10').future);
    sub.close();

    final line = c.read(insightsListProvider).requireValue.items.single;
    expect(line.writtenAt, later);
    expect(line.summarySource, SummarySource.template);
    expect(repo.listCalls, [null]);

    // A month the full list does not have yet reloads the list.
    repo.months['2026-11'] = Insight(
      month: '2026-11',
      monthLabel: 'November 2026',
      summary: again.summary,
      summarySource: SummarySource.ai,
      writtenAt: later,
      changedSinceWritten: false,
      facts: again.facts,
    );
    await c.read(insightProvider('2026-11').future);
    await c.read(insightsListProvider.future);
    expect(repo.listCalls, [null, null]);
  });
}
