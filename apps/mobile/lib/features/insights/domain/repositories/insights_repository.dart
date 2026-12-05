import '../entities/insight.dart';

/// The insights routes (spec 13.4). Every call throws a `Failure` on error;
/// a month without an insight is `ApiFailure(NOT_FOUND)`.
abstract interface class InsightsRepository {
  /// GET /v1/insights: months newest first.
  Future<InsightPage> list({String? cursor, int limit = 20});

  /// GET /v1/insights/{month}: the stored summary and the live facts.
  Future<Insight> month(String month);

  /// POST /v1/insights/{month}/generate: writes the month's insight again now
  /// with AI (a past or the current month). AI_UNAVAILABLE keeps the old one.
  Future<GeneratedInsight> generate(String month);
}
