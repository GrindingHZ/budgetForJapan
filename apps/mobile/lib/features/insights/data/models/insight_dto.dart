import '../../domain/entities/insight.dart';

/// JSON of the insights routes (schemas InsightListDto, InsightListItemDto,
/// InsightDto, InsightFactDto, GenerateInsightsResultDto). The field lists
/// are checked against the contract by test/features/insights.
abstract final class InsightDto {
  static const listSchema = 'InsightListDto';
  static const listItemSchema = 'InsightListItemDto';
  static const insightSchema = 'InsightDto';
  static const factSchema = 'InsightFactDto';
  static const generateSchema = 'GenerateInsightsResultDto';

  static const listFields = ['items', 'nextCursor'];
  static const listItemFields = [
    'month',
    'monthLabel',
    'summarySource',
    'writtenAt',
  ];
  static const insightFields = [
    'month',
    'monthLabel',
    'summarySource',
    'writtenAt',
    'summary',
    'changedSinceWritten',
    'facts',
  ];
  static const factFields = ['id', 'priority', 'text', 'display'];
  static const generateFields = ['month', 'written', 'ai', 'template'];

  static DateTime _time(Object? v) =>
      (v is String ? DateTime.tryParse(v) : null)?.toUtc() ??
      DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);

  static InsightMonth listItem(Map<String, Object?> j) => InsightMonth(
    month: j['month']! as String,
    monthLabel: (j['monthLabel'] as String?) ?? j['month']! as String,
    summarySource: SummarySource.parse(j['summarySource']),
    writtenAt: _time(j['writtenAt']),
  );

  static InsightPage page(Map<String, Object?> j) => InsightPage([
    for (final i in (j['items'] as List? ?? const []))
      listItem((i as Map).cast<String, Object?>()),
  ], j['nextCursor'] as String?);

  static InsightFact fact(Map<String, Object?> j) => InsightFact(
    id: j['id']! as String,
    priority: (j['priority'] as num?)?.toInt() ?? 0,
    text: j['text']! as String,
    display: [
      for (final d in (j['display'] as List? ?? const [])) d.toString(),
    ],
  );

  static Insight insight(Map<String, Object?> j) {
    final facts = [
      for (final f in (j['facts'] as List? ?? const []))
        fact((f as Map).cast<String, Object?>()),
    ]..sort((a, b) => a.priority.compareTo(b.priority));
    return Insight(
      month: j['month']! as String,
      monthLabel: (j['monthLabel'] as String?) ?? j['month']! as String,
      summary: (j['summary'] as String?) ?? '',
      summarySource: SummarySource.parse(j['summarySource']),
      writtenAt: _time(j['writtenAt']),
      changedSinceWritten: j['changedSinceWritten'] == true,
      facts: facts,
    );
  }

  static GenerateResult generate(Map<String, Object?> j) => GenerateResult(
    month: j['month']! as String,
    written: (j['written'] as num?)?.toInt() ?? 0,
    ai: (j['ai'] as num?)?.toInt() ?? 0,
    template: (j['template'] as num?)?.toInt() ?? 0,
  );
}
