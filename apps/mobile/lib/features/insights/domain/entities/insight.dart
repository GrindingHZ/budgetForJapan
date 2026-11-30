// Monthly insights (spec 9). The server calculates the facts and stores the
// summary; the app only shows them.

/// Who wrote the stored summary (BR-INS-04).
enum SummarySource {
  /// Written by AI from the facts and passed validation.
  ai,

  /// The plain template built from the top facts (AI failed twice).
  template;

  static SummarySource parse(Object? v) =>
      v == 'ai' ? SummarySource.ai : SummarySource.template;
}

/// One month in the Insights list.
class InsightMonth {
  const InsightMonth({
    required this.month,
    required this.monthLabel,
    required this.summarySource,
    required this.writtenAt,
  });

  /// `YYYY-MM` (MYT).
  final String month;
  final String monthLabel;
  final SummarySource summarySource;
  final DateTime writtenAt;
}

/// A page of [InsightMonth]s, newest first. [nextCursor] is null at the end.
class InsightPage {
  const InsightPage(this.items, this.nextCursor);

  final List<InsightMonth> items;
  final String? nextCursor;
}

/// One fact (F01–F11, spec 9.1), recalculated live (BR-INS-06).
class InsightFact {
  const InsightFact({
    required this.id,
    required this.priority,
    required this.text,
    this.display = const [],
  });

  final String id;
  final int priority;
  final String text;

  /// Every value of the line exactly as shown (TR-AI-13).
  final List<String> display;
}

/// One month's insight: the stored summary and the live facts.
class Insight {
  const Insight({
    required this.month,
    required this.monthLabel,
    required this.summary,
    required this.summarySource,
    required this.writtenAt,
    required this.changedSinceWritten,
    required this.facts,
  });

  final String month;
  final String monthLabel;
  final String summary;
  final SummarySource summarySource;
  final DateTime writtenAt;

  /// BR-INS-06: a live fact differs from those the summary was written from.
  final bool changedSinceWritten;

  /// BR-INS-05: in priority order.
  final List<InsightFact> facts;
}

/// The result of the dev "Generate now" (POST /v1/dev/insights/{month}/generate).
class GenerateResult {
  const GenerateResult({
    required this.month,
    required this.written,
    required this.ai,
    required this.template,
  });

  final String month;
  final int written;
  final int ai;
  final int template;
}
