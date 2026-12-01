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

/** POST /v1/dev/push-test (spec 13.4, dev only). */
@ApiTags('dev')
@ApiAuthed()
@Controller('dev')
export class NotificationsDevController {
  constructor(private readonly notifications: NotificationsService) {}

  @Post('push-test')
  @HttpCode(200)
  @ApiOperation({
    operationId: 'devPushTest',
    summary: 'Send a test push to the caller (dev only)',
  })
  @ApiOkResponse({ type: PushTestResultDto })
  pushTest(@CurrentUser() user: User): Promise<PushTestResultDto> {
    return this.notifications.sendTest(user.id);
  }
}

/** Registered only with dev auth outside production (see AppModule.register). */
@Module({ imports: [NotificationsModule], controllers: [NotificationsDevController] })
export class NotificationsDevModule {}
