import { Controller, HttpCode, Module, Post } from '@nestjs/common';
import { ApiOkResponse, ApiOperation, ApiProperty, ApiTags } from '@nestjs/swagger';
import { CurrentUser } from '../../common/auth/auth.decorators';
import { ApiAuthed } from '../../common/dto/api-docs.decorators';
import { User } from '../users/entities/user.entity';
import { NotificationsModule } from './notifications.module';
import { NotificationsService } from './notifications.service';

export class PushTestResultDto {
  @ApiProperty({ description: 'Devices of the caller with a push token.' })
  devices!: number;

  @ApiProperty({ description: 'false = the server has no FCM credentials (log-only sender).' })
  pushEnabled!: boolean;
}

/** e2e test mode only. */
@ApiTags('dev')
@ApiAuthed()
@Controller('dev')
export class NotificationsDevController {
  constructor(private readonly notifications: NotificationsService) {}

  @Post('push-test')
  @HttpCode(200)
  @ApiOperation({
    operationId: 'devPushTest',
    summary: 'Send a test push to the caller (e2e test mode only)',
  })
  @ApiOkResponse({ type: PushTestResultDto })
  pushTest(@CurrentUser() user: User): Promise<PushTestResultDto> {
    return this.notifications.sendTest(user.id);
  }
}

/** Imported only with the e2e test seam AppConfig.devAuth. */
@Module({ imports: [NotificationsModule], controllers: [NotificationsDevController] })
export class NotificationsDevModule {}
