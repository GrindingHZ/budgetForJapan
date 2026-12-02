import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { Type } from 'class-transformer';
import { IsInt, IsOptional, IsString, Max, MaxLength, Min } from 'class-validator';
import { MAX_PAGE_LIMIT } from '../../../common/pagination/cursor';
import {
  NOTIFICATION_EVENTS,
  NotificationEvent,
} from '../../users/entities/notification-setting.entity';
import { NOTIFICATION_TARGET_TYPES, NotificationTargetType } from '../notifications.rules';

export class NotificationsQueryDto {
  @ApiPropertyOptional({
    description:
      'nextCursor of an earlier response. Omitted: only items from the last 24 hours are returned.',
  })
  @IsOptional()
  @IsString()
  @MaxLength(500)
  after?: string;

  @ApiPropertyOptional({ minimum: 1, maximum: MAX_PAGE_LIMIT, default: MAX_PAGE_LIMIT })
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(MAX_PAGE_LIMIT)
  limit?: number;
}

export class NotificationTargetDto {
  @ApiProperty({ enum: NOTIFICATION_TARGET_TYPES, enumName: 'NotificationTargetType' })
  type!: NotificationTargetType;

  @ApiProperty({
    description:
      'post: post id; group: group id; friends: friend request id (friend_request_received) or the new friend’s user id (friend_request_accepted); insight: month YYYY-MM.',
  })
  id!: string;
}

export class NotificationDto {
  @ApiProperty({ format: 'uuid' })
  id!: string;

  @ApiProperty({ enum: NOTIFICATION_EVENTS, enumName: 'NotificationEvent' })
  type!: NotificationEvent;

  @ApiProperty({ example: 'BoLui' })
  title!: string;

  @ApiProperty({ example: 'Mei Ling wants to be friends' })
  body!: string;

  @ApiProperty({ type: NotificationTargetDto, nullable: true })
  target!: NotificationTargetDto | null;

  @ApiProperty({ format: 'date-time' })
  createdAt!: string;
}

export class NotificationListDto {
  @ApiProperty({ type: [NotificationDto], description: 'Oldest first.' })
  items!: NotificationDto[];

  @ApiProperty({
    type: String,
    nullable: true,
    description:
      'Position after the last item; store it and pass it as `after` next time. Null when items is empty (keep the previous cursor). A full page means more may follow.',
  })
  nextCursor!: string | null;
}
