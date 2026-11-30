import { DataSource } from 'typeorm';
import { buildDataSourceOptions } from './data-source.options';

/** DataSource for the TypeORM CLI (migration:run / migration:generate). Reads DATABASE_URL. */
if (!process.env.DATABASE_URL) {
  try {
    process.loadEnvFile('.env');
  } catch {
    // No .env file: DATABASE_URL must come from the environment.
  }
}

const url = process.env.DATABASE_URL;
if (!url) throw new Error('DATABASE_URL is required');

export default new DataSource(buildDataSourceOptions(url));
