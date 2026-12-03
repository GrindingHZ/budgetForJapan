import 'package:workmanager/workmanager.dart';

import '../../domain/repositories/ai_reading_repositories.dart';

/// The workmanager task of the AI reading (BR-AIX-06).
abstract final class AiReadingTask {
  static const name = 'bolui.aiReading';
}

/// Enqueues one AI reading run with a network constraint. Each call appends
/// a run, so a card saved while a run is past its claim still gets one; a run
/// with nothing due ends after one query. Expedited only from Android 12: on
/// older versions an expedited worker needs foreground info that the plugin's
/// worker does not give.
class WorkmanagerAiReadingScheduler implements AiReadingScheduler {
  WorkmanagerAiReadingScheduler({required Future<int> Function() sdkInt})
    : _sdkInt = sdkInt;

  final Future<int> Function() _sdkInt;

  static const _expeditedFromSdk = 31;

  @override
  Future<void> schedule() async {
    var expedited = false;
    try {
      expedited = await _sdkInt() >= _expeditedFromSdk;
    } catch (_) {}
    await Workmanager().registerOneOffTask(
      AiReadingTask.name,
      AiReadingTask.name,
      constraints: Constraints(networkType: NetworkType.connected),
      existingWorkPolicy: ExistingWorkPolicy.append,
      expedited: expedited,
      outOfQuotaPolicy: expedited
          ? OutOfQuotaPolicy.runAsNonExpeditedWorkRequest
          : null,
    );
  }
}
