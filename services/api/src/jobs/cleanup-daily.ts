import { CLEANUP_DAILY } from './job-definitions';
import { runJob } from './job-runner';

/** By hand: node dist/jobs/cleanup-daily.js (the API runs it daily at 03:00 MYT). */
if (require.main === module) void runJob(CLEANUP_DAILY, { exit: true });
