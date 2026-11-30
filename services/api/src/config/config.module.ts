import { DynamicModule, Global, Module } from '@nestjs/common';
import { ConfigModule } from '@nestjs/config';
import { AppConfig } from './app-config';
import { validateEnv } from './env.schema';

@Global()
@Module({})
export class AppConfigModule {
  /**
   * Loads `.env` (outside tests) through @nestjs/config, validates the result with the
   * zod schema and exposes a typed AppConfig. Pass `config` to inject a ready instance.
   */
  static forRoot(config?: AppConfig): DynamicModule {
    const nestConfig = ConfigModule.forRoot({
      isGlobal: true,
      ignoreEnvFile: process.env.NODE_ENV === 'test' || config !== undefined,
      validate: config ? () => ({}) : validateEnv,
    });
    return {
      module: AppConfigModule,
      imports: [nestConfig],
      providers: [{ provide: AppConfig, useFactory: () => config ?? AppConfig.fromEnv() }],
      exports: [AppConfig],
    };
  }
}
