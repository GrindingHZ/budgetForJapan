import { InsightsService } from '../modules/insights/insights.service';
import { runJob } from './job-runner';

/**
 * node dist/jobs/insights-monthly.js (EventBridge, 1st of the month 00:30 MYT, BR-INS-01).
 * Builds the previous MYT month's insights under the job's advisory lock (TR-JOB-01).
 */
if (require.main === module) {
  void runJob('insights-monthly', InsightsService, (s) => s.runMonthlyJob(), { exit: true });
}
