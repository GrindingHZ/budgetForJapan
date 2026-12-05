import '../entities/capture_template.dart';

/// The learned templates, promotion channels and queued feedback on the
/// phone (ADR 0025). The capture isolate only reads templates and channels.
abstract interface class TemplateStore {
  /// The trusted templates of [app], newest first.
  Future<List<CaptureTemplate>> trustedFor(String app);

  Future<bool> isPromoChannel(String app, String channel);

  /// The `since` of the next template fetch; null before the first.
  Future<String?> since();

  /// Upserts the trusted templates, removes the rejected ones, replaces the
  /// promotion channels and keeps the cursor. One transaction.
  Future<void> apply(TemplateUpdate update);

  /// Queues a vote; a later vote for the same template replaces it.
  Future<void> queueFeedback(String templateId, {required bool isPayment});

  /// Queued votes, oldest first.
  Future<List<TemplateVote>> feedback({required int limit});

  /// Removes sent votes. A vote queued again since stays.
  Future<void> removeFeedback(List<TemplateVote> sent);
}

/// GET /v1/capture/templates and POST /v1/capture/feedback. Throw on any
/// failure.
abstract interface class CaptureTemplatesApi {
  Future<TemplateUpdate> templates({String? since});

  /// At most [maxFeedback] items per call.
  Future<void> feedback(List<TemplateVote> items);

  static const int maxFeedback = 50;
}
