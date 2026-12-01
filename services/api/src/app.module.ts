import { DynamicModule, Module } from '@nestjs/common';
import { APP_FILTER, APP_GUARD } from '@nestjs/core';
import { ThrottlerModule } from '@nestjs/throttler';
import { LoggerModule } from 'nestjs-pino';
import { AllExceptionsFilter } from './common/errors/all-exceptions.filter';
import { AppVersionGuard } from './common/guards/app-version.guard';
import { GlobalAuthGuard } from './common/guards/auth.guards';
import { ProfileRequirementsGuard } from './common/guards/profile-requirements.guard';
import { UserThrottlerGuard } from './common/guards/user-throttler.guard';
import { pinoHttpParams } from './common/logging/logger.config';
import { ClockModule } from './common/time/clock';
import { AppConfig } from './config/app-config';
import { AppConfigModule } from './config/config.module';
import { DatabaseModule } from './database/database.module';
import { AuthModule } from './modules/auth/auth.module';
import { ClerkModule } from './modules/auth/clerk/clerk.module';
import { CategoriesModule } from './modules/categories/categories.module';
import { DevModule } from './modules/dev/dev.module';
import { DevicesModule } from './modules/devices/devices.module';
import { FriendsModule } from './modules/friends/friends.module';
import { GroupsModule } from './modules/groups/groups.module';
import { HealthModule } from './modules/health/health.module';
import { LeaderboardModule } from './modules/leaderboard/leaderboard.module';
import { InsightsDevModule } from './modules/insights/insights-dev.module';
import { InsightsModule } from './modules/insights/insights.module';
import { MediaModule } from './modules/media/media.module';
import { NotificationsDevModule } from './modules/notifications/notifications-dev.controller';
import { NotificationsModule } from './modules/notifications/notifications.module';
import { PaymentsModule } from './modules/payments/payments.module';
import { PostsModule } from './modules/posts/posts.module';
import { SuggestionsModule } from './modules/suggestions/suggestions.module';
import { SyncModule } from './modules/sync/sync.module';
import { UsersModule } from './modules/users/users.module';

export interface AppModuleOptions {
  config: AppConfig;
  /** false = no database connection (OpenAPI generation). */
  connectDatabase?: boolean;
}

/** TR-SEC-02: 120 requests per minute per user. */
export const GENERAL_RATE_LIMIT = { ttl: 60_000, limit: 120 };

/** Core modules shared by the HTTP app and the job runner. */
export function coreImports(options: AppModuleOptions) {
  return [
    AppConfigModule.forRoot(options.config),
    LoggerModule.forRoot(pinoHttpParams(options.config.logLevel)),
    DatabaseModule.forRoot({ connect: options.connectDatabase ?? true }),
    ClockModule,
    ClerkModule,
    MediaModule,
  ];
}

@Module({})
export class AppModule {
  static register(options: AppModuleOptions): DynamicModule {
    const { config } = options;
    return {
      module: AppModule,
      imports: [
        ...coreImports(options),
        ThrottlerModule.forRoot({ throttlers: [{ name: 'default', ...GENERAL_RATE_LIMIT }] }),
        HealthModule,
        AuthModule,
        UsersModule,
        DevicesModule,
        CategoriesModule,
        PaymentsModule,
        SuggestionsModule,
        GroupsModule,
        NotificationsModule,
        FriendsModule,
        PostsModule,
        LeaderboardModule,
        SyncModule,
        InsightsModule,
        // Dev-only routes must not exist in production (TR-AUT-02).
        ...(config.isDevAuth ? [DevModule] : []),
        ...(config.isDevAuth ? [InsightsDevModule] : []),
        ...(config.isDevAuth ? [NotificationsDevModule] : []),
      ],
      providers: [
        { provide: APP_FILTER, useClass: AllExceptionsFilter },
        // Order matters: version/env check, then auth, then profile requirements, then rate limit.
        { provide: APP_GUARD, useClass: AppVersionGuard },
        { provide: APP_GUARD, useExisting: GlobalAuthGuard },
        { provide: APP_GUARD, useClass: ProfileRequirementsGuard },
        { provide: APP_GUARD, useClass: UserThrottlerGuard },
      ],
    };
  }
}
