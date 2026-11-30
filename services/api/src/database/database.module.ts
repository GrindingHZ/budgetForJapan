import {
  DynamicModule,
  Global,
  Inject,
  Logger,
  Module,
  OnApplicationShutdown,
} from '@nestjs/common';
import { DataSource } from 'typeorm';
import { AppConfig } from '../config/app-config';
import { buildDataSourceOptions } from './data-source.options';

export interface DatabaseModuleOptions {
  /** Build metadata without connecting (OpenAPI generation needs no database). */
  connect: boolean;
}

/**
 * Provides the TypeORM DataSource. Repositories inject DataSource and resolve entity
 * repositories lazily, so the app can boot without a connection for OpenAPI generation.
 */
@Global()
@Module({})
export class DatabaseModule implements OnApplicationShutdown {
  private static readonly logger = new Logger('Database');

  constructor(@Inject(DataSource) private readonly dataSource: DataSource) {}

  static forRoot(options: DatabaseModuleOptions = { connect: true }): DynamicModule {
    return {
      module: DatabaseModule,
      providers: [
        {
          provide: DataSource,
          inject: [AppConfig],
          useFactory: async (config: AppConfig) => {
            const ds = new DataSource(buildDataSourceOptions(config.databaseUrl));
            if (options.connect) {
              await ds.initialize();
              DatabaseModule.logger.log('Database connected');
            }
            return ds;
          },
        },
      ],
      exports: [DataSource],
    };
  }

  async onApplicationShutdown(): Promise<void> {
    if (this.dataSource.isInitialized) await this.dataSource.destroy();
  }
}
