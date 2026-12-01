import { CleanupService } from './cleanup/cleanup.service';
import { runJob } from './job-runner';

/** node dist/jobs/cleanup-daily.js (EventBridge, daily 03:00 MYT). */
if (require.main === module) {
  void runJob('cleanup-daily', CleanupService, (s) => s.run(), { exit: true });
}
