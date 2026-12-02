import { INSIGHTS_MONTHLY } from './job-definitions';
import { runJob } from './job-runner';

/** By hand: node dist/jobs/insights-monthly.js (the API runs it on the 1st at 00:30 MYT). */
if (require.main === module) void runJob(INSIGHTS_MONTHLY, { exit: true });
