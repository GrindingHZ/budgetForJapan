import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { IsIn, IsOptional, IsString, IsUUID, MaxLength } from 'class-validator';
import { PageQueryDto } from '../../../common/pagination/cursor';
import { UserSummaryDto } from '../../users/dto/me.dto';
import { FRIEND_REQUEST_STATUSES, FriendRequestStatus } from '../entities/friend-request.entity';

/** Exactly one of username or friendCode (BR-FRD-01). */
export class CreateFriendRequestDto {
  @ApiPropertyOptional({ description: 'Exact username, any case.', example: 'aiman' })
  @IsOptional()
  @IsString()
  @MaxLength(40)
  username?: string;

  @ApiPropertyOptional({
    description: 'Friend code from the QR (the bare code or the bolui://friend/<code> link).',
    example: 'K7Q2MZ9D',
  })
  @IsOptional()
  @IsString()
  @MaxLength(64)
  friendCode?: string;
}

export const REQUEST_DIRECTIONS = ['in', 'out'] as const;
export type RequestDirection = (typeof REQUEST_DIRECTIONS)[number];

export class FriendRequestListQueryDto extends PageQueryDto {
  @ApiProperty({ enum: REQUEST_DIRECTIONS, description: 'in = received, out = sent.' })
  @IsIn(REQUEST_DIRECTIONS)
  direction!: RequestDirection;
}

export class FriendRequestDto {
  @ApiProperty({ format: 'uuid' })
  id!: string;

  @ApiProperty({ enum: REQUEST_DIRECTIONS, description: 'From the caller’s point of view.' })
  direction!: RequestDirection;

  @ApiProperty({ type: () => UserSummaryDto, description: 'The other person.' })
  user!: UserSummaryDto;

  @ApiProperty({ enum: FRIEND_REQUEST_STATUSES })
  status!: FriendRequestStatus;

  @ApiProperty({ format: 'date-time' })
  createdAt!: string;

  @ApiProperty({ format: 'date-time', description: '30 days after createdAt (BR-FRD-02).' })
  expiresAt!: string;
}

export class FriendRequestPageDto {
  @ApiProperty({ type: () => [FriendRequestDto] })
  items!: FriendRequestDto[];

  @ApiProperty({ type: String, nullable: true })
  nextCursor!: string | null;
}

export class FriendDto {
  @ApiProperty({ type: () => UserSummaryDto })
  user!: UserSummaryDto;

  @ApiProperty({ format: 'date-time', description: 'Friends since.' })
  since!: string;
}

export class FriendPageDto {
  @ApiProperty({ type: () => [FriendDto], description: 'Ordered by display name.' })
  items!: FriendDto[];

  @ApiProperty({ type: String, nullable: true })
  nextCursor!: string | null;
}

export class CreateBlockDto {
  @ApiProperty({ format: 'uuid' })
  @IsUUID('all')
  userId!: string;
}

export class BlockDto {
  @ApiProperty({ type: () => UserSummaryDto })
  user!: UserSummaryDto;

  @ApiProperty({ format: 'date-time' })
  blockedAt!: string;
}

export class BlockPageDto {
  @ApiProperty({ type: () => [BlockDto] })
  items!: BlockDto[];

  @ApiProperty({ type: String, nullable: true })
  nextCursor!: string | null;
}
