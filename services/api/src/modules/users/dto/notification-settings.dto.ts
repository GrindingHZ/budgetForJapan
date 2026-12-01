import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { IsBoolean, IsOptional } from 'class-validator';
import { NotificationEvent } from '../entities/notification-setting.entity';

/** Wire name (camelCase) for each event type (BR-PSH-01). */
export const EVENT_FIELDS: Record<NotificationEvent, keyof NotificationSettingsDto> = {
  friend_request_received: 'friendRequestReceived',
  friend_request_accepted: 'friendRequestAccepted',
  join_request: 'joinRequest',
  join_approved: 'joinApproved',
  new_post: 'newPost',
  reaction: 'reaction',
  insight_ready: 'insightReady',
};

export class NotificationSettingsDto {
  @ApiProperty() friendRequestReceived!: boolean;
  @ApiProperty() friendRequestAccepted!: boolean;
  @ApiProperty() joinRequest!: boolean;
  @ApiProperty() joinApproved!: boolean;
  @ApiProperty() newPost!: boolean;
  @ApiProperty() reaction!: boolean;
  @ApiProperty() insightReady!: boolean;
}

export class UpdateNotificationSettingsDto {
  @ApiPropertyOptional() @IsOptional() @IsBoolean() friendRequestReceived?: boolean;
  @ApiPropertyOptional() @IsOptional() @IsBoolean() friendRequestAccepted?: boolean;
  @ApiPropertyOptional() @IsOptional() @IsBoolean() joinRequest?: boolean;
  @ApiPropertyOptional() @IsOptional() @IsBoolean() joinApproved?: boolean;
  @ApiPropertyOptional() @IsOptional() @IsBoolean() newPost?: boolean;
  @ApiPropertyOptional() @IsOptional() @IsBoolean() reaction?: boolean;
  @ApiPropertyOptional() @IsOptional() @IsBoolean() insightReady?: boolean;
}
