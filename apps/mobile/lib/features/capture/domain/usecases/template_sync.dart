import '../repositories/template_repositories.dart';

/// ADR 0025: sends the queued template feedback, then fetches template
/// changes since the last fetch. Runs with the AI reading drain (signed in,
/// online). Never throws: a failure waits for the next run.
class TemplateSync {
  TemplateSync({
    required TemplateStore store,
    required CaptureTemplatesApi api,
    int maxFeedbackBatches = 10,
  }) : _store = store,
       _api = api,
       _maxFeedbackBatches = maxFeedbackBatches;

  final TemplateStore _store;
  final CaptureTemplatesApi _api;
  final int _maxFeedbackBatches;

  Future<void> run() async {
    try {
      for (var i = 0; i < _maxFeedbackBatches; i++) {
        final votes = await _store.feedback(
          limit: CaptureTemplatesApi.maxFeedback,
        );
        if (votes.isEmpty) break;
        await _api.feedback(votes);
        await _store.removeFeedback(votes);
        if (votes.length < CaptureTemplatesApi.maxFeedback) break;
      }
    } catch (_) {}
    try {
      await _store.apply(await _api.templates(since: await _store.since()));
    } catch (_) {}
  }
}
