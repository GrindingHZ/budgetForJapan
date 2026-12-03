import 'package:workmanager/workmanager.dart';

import 'features/capture/data/services/ai_reading_work.dart';
import 'features/capture/data/services/background_ai_reading.dart';
import 'features/sync/data/services/background_sync.dart';

/// The workmanager callback of every task. Each run has its own isolate.
/// TR-SYN-04: the periodic sync. BR-AIX-06: the one-off AI reading after a
/// capture.
@pragma('vm:entry-point')
void backgroundTaskDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    if (task == AiReadingTask.name) {
      await runBackgroundAiReading();
    } else {
      await runBackgroundSync();
    }
    return true;
  });
}
