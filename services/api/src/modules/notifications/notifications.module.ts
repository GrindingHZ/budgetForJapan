import { Logger, Module } from '@nestjs/common';
import { AppConfig } from '../../config/app-config';
import { DevicesModule } from '../devices/devices.module';
import { NotificationsRepository } from './notifications.repository';
import { NotificationsService } from './notifications.service';
import { FcmPushSender, LogPushSender, PushSender } from './push-sender';

/**
 * Push notifications (spec 7.5, 13.2). Other modules import this module and call
 * NotificationsService.notify(event, recipientUserIds, payload).
 * FCM_SERVICE_ACCOUNT_JSON empty → LogPushSender (log only; records messages for tests).
 */
@Module({
  imports: [DevicesModule],
  providers: [
    {
      provide: PushSender,
      inject: [AppConfig],
      useFactory: (config: AppConfig): PushSender => {
        if (!config.fcmServiceAccountJson) return new LogPushSender();
        try {
          return FcmPushSender.fromServiceAccountJson(config.fcmServiceAccountJson);
        } catch (err) {
          if (config.isProduction) throw err;
          new Logger('NotificationsModule').error(
            { err: err instanceof Error ? err.message : String(err) },
            'FCM_SERVICE_ACCOUNT_JSON is not valid; push is log-only',
          );
          return new LogPushSender();
        }
      },
    },
    NotificationsRepository,
    NotificationsService,
  ],
  exports: [NotificationsService, PushSender],
})
export class NotificationsModule {}
