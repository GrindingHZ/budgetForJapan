import { INestApplicationContext, Logger, Type } from '@nestjs/common';
import { NestFactory } from '@nestjs/core';
import { DataSource } from 'typeorm';
import { AppConfig } from '../config/app-config';
import { advisoryLockKey } from './job-lock.rules';
import { JobsModule } from './jobs.module';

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

/**
 * Entry point shared by every `node dist/jobs/<name>.js`: boots a Nest application context
 * (no HTTP), takes the lock, runs the job, closes and exits.
 */
export async function runJob<S, T>(
  jobName: string,
  service: Type<S>,
  body: (service: S) => Promise<T>,
  options: { config?: AppConfig; exit?: boolean } = {},
): Promise<JobOutcome<T>> {
  const config = options.config ?? AppConfig.fromEnv(process.env);
  const logger = new Logger(`job:${jobName}`);
  let app: INestApplicationContext | undefined;
  try {
    app = await NestFactory.createApplicationContext(JobsModule.register(config), {
      logger: ['error', 'warn', 'log'],
    });
    const svc = app.get(service);
    const outcome = await withAdvisoryLock(app.get(DataSource), jobName, () => body(svc));
    logger.log(
      outcome.ran ? `done ${JSON.stringify(outcome.result)}` : 'already running elsewhere; skipped',
    );
    await app.close();
    if (options.exit) process.exit(0);
    return outcome;
  } catch (err) {
    logger.error(err instanceof Error ? (err.stack ?? err.message) : String(err));
    if (app) await app.close();
    if (options.exit) process.exit(1);
    throw err;
  }
}
