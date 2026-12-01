import { AccountDeletionService } from '../modules/users/account-deletion.service';
import { runJob } from './job-runner';

/** node dist/jobs/account-deletion.js (EventBridge, every 15 min). BR-ACC-08. */
if (require.main === module) {
  void runJob(
    'account-deletion',
    AccountDeletionService,
    async (s) => {
      const reports = await s.processPending();
      return { deleted: reports.length };
    },
    { exit: true },
  );
}
