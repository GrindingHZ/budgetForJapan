import { Controller, Get, Query } from '@nestjs/common';
import { ApiOkResponse, ApiOperation, ApiTags } from '@nestjs/swagger';
import { CurrentUser, RequiresConsent } from '../../common/auth/auth.decorators';
import { ApiAuthed, ApiErrors } from '../../common/dto/api-docs.decorators';
import { User } from '../users/entities/user.entity';
import { NotificationListDto, NotificationsQueryDto } from './dto/notifications.dto';
import { NotificationsService } from './notifications.service';

@ApiTags('notifications')
@ApiAuthed()
@RequiresConsent()
@ApiErrors({ status: 403, codes: 'CONSENT_REQUIRED' })
@Controller('me/notifications')
export class NotificationsController {
  constructor(private readonly notifications: NotificationsService) {}

  @Get()
  @ApiOperation({
    operationId: 'listNotifications',
    summary: 'Inbox items after a cursor, oldest first; the app shows them as local notifications',
  })
  @ApiOkResponse({ type: NotificationListDto })
  list(@CurrentUser() user: User, @Query() q: NotificationsQueryDto): Promise<NotificationListDto> {
    return this.notifications.list(user.id, q.after, q.limit);
  }
}
