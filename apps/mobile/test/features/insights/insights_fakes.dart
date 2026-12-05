import 'package:bolui/core/error/failure.dart';
import 'package:bolui/features/insights/domain/entities/insight.dart';
import 'package:bolui/features/insights/domain/repositories/insights_repository.dart';

final writtenAt = DateTime.utc(2026, 10, 31, 16, 30);

InsightMonth monthItem(
  String month,
  String label, {
  SummarySource source = SummarySource.ai,
}) => InsightMonth(
  month: month,
  monthLabel: label,
  summarySource: source,
  writtenAt: writtenAt,
);

const factF01 = InsightFact(
  id: 'F01',
  priority: 1,
  text: 'Needs RM 1,240.00 of RM 1,500.00 (83%), on track',
  display: ['RM 1,240.00', 'RM 1,500.00', '83%'],
);
const factF03 = InsightFact(
  id: 'F03',
  priority: 2,
  text:
      'Food & Dining is up from the average of recent months: RM 812.40 against RM 590.10 (38% more)',
);
const factF05 = InsightFact(
  id: 'F05',
  priority: 5,
  text: 'ZUS Coffee: 9 payments under RM 30, RM 121.50 in total',
);

Insight insight({
  SummarySource source = SummarySource.ai,
  bool changed = false,
  List<InsightFact> facts = const [factF01, factF03, factF05],
}) => Insight(
  month: '2026-10',
  monthLabel: 'October 2026',
  summary:
      'Food & Dining went up to RM 812.40, mostly from ZUS Coffee. Needs stayed on track at 83%.',
  summarySource: source,
  writtenAt: writtenAt,
  changedSinceWritten: changed,
  facts: facts,
);

class FakeInsightsRepository implements InsightsRepository {
  FakeInsightsRepository({this.pages = const [], Map<String, Insight>? months})
    : months = months ?? {};

  /// Pages by cursor: page 0 for no cursor, then 'c1', 'c2', ...
  List<InsightPage> pages;
  Map<String, Insight> months;
  final listCalls = <String?>[];
  final monthCalls = <String>[];

  @override
  Future<InsightPage> list({String? cursor, int limit = 20}) async {
    listCalls.add(cursor);
    if (pages.isEmpty) return const InsightPage([], null);
    final i = cursor == null ? 0 : int.parse(cursor.substring(1));
    return pages[i];
  }

  @override
  Future<Insight> month(String month) async {
    monthCalls.add(month);
    final m = months[month];
    if (m == null) throw const ApiFailure('NOT_FOUND', statusCode: 404);
    return m;
  }

  final generateCalls = <String>[];

  /// Thrown by [generate] for that month.
  final generateErrors = <String, Object>{};

  @override
  Future<GeneratedInsight> generate(String month) async {
    generateCalls.add(month);
    final e = generateErrors[month];
    if (e != null) throw e;
    return GeneratedInsight(month: month, written: true, template: false);
  }
}
