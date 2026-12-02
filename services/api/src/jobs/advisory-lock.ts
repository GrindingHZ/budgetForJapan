import { DataSource } from 'typeorm';
import { advisoryLockKey } from './job-lock.rules';

export type JobOutcome<T> = { ran: true; result: T } | { ran: false; reason: 'locked' };

/**
 * Runs a job body while holding a session-level Postgres advisory lock, so a double start
 * does nothing (TR-JOB-01). The lock lives on one dedicated connection.
 */
export async function withAdvisoryLock<T>(
  dataSource: DataSource,
  jobName: string,
  body: () => Promise<T>,
): Promise<JobOutcome<T>> {
  const qr = dataSource.createQueryRunner();
  await qr.connect();
  const key = advisoryLockKey(jobName);
  try {
    const rows = (await qr.query('SELECT pg_try_advisory_lock($1::bigint) AS locked', [key])) as {
      locked: boolean;
    }[];
    if (!rows[0]?.locked) return { ran: false, reason: 'locked' };
    try {
      return { ran: true, result: await body() };
    } finally {
      await qr.query('SELECT pg_advisory_unlock($1::bigint)', [key]);
    }
  } finally {
    await qr.release();
  }
}
