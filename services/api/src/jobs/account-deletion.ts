import { ACCOUNT_DELETION } from './job-definitions';
import { runJob } from './job-runner';

/** By hand: node dist/jobs/account-deletion.js (the API runs it every 15 min). */
if (require.main === module) void runJob(ACCOUNT_DELETION, { exit: true });
