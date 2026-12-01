import { existsSync } from 'node:fs';
import { DataSource } from 'typeorm';
import { databaseUrlFromEnv } from '../config/env.schema';
import { buildDataSourceOptions } from './data-source.options';

/** DataSource for the TypeORM CLI (migration:run / migration:generate). */
if (!process.env.DATABASE_URL && existsSync('.env')) process.loadEnvFile('.env');

export default new DataSource(buildDataSourceOptions(databaseUrlFromEnv()));
