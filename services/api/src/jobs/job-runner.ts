import { INestApplicationContext, Logger } from '@nestjs/common';
import { NestFactory } from '@nestjs/core';
import { DataSource } from 'typeorm';
import { AppConfig } from '../config/app-config';
import { JobOutcome, withAdvisoryLock } from './advisory-lock';
import { JobDefinition } from './job-definitions';
import { JobsModule } from './jobs.module';

/**
 * Entry point shared by every `node dist/jobs/<name>.js`: boots a Nest application context
 * (no HTTP), takes the lock, runs the job, closes and exits.
 */
export async function runJob<S, T>(
  job: JobDefinition<S, T>,
  options: { config?: AppConfig; exit?: boolean } = {},
): Promise<JobOutcome<T>> {
  const config = options.config ?? AppConfig.fromEnv(process.env);
  const logger = new Logger(`job:${job.name}`);
  let app: INestApplicationContext | undefined;
  try {
    app = await NestFactory.createApplicationContext(JobsModule.register(config), {
      logger: ['error', 'warn', 'log'],
    });
    const svc = app.get(job.service);
    const outcome = await withAdvisoryLock(app.get(DataSource), job.name, () => job.run(svc));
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
