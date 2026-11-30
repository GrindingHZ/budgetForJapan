import { ApiProperty } from '@nestjs/swagger';
import { IsString, MaxLength } from 'class-validator';
import { UserSummaryDto } from '../../users/dto/me.dto';
import { JOIN_REQUEST_STATUSES, JoinRequestStatus } from '../entities/join-request.entity';
import { MAX_GROUP_MEMBERS } from '../groups.rules';

export class CreateGroupDto {
  @ApiProperty({ minLength: 1, maxLength: 40, example: 'Housemates' })
  @IsString()
  @MaxLength(80)
  name!: string;
}

export class RenameGroupDto extends CreateGroupDto {}

export class GroupMemberDto {
  @ApiProperty({ type: () => UserSummaryDto })
  user!: UserSummaryDto;

  @ApiProperty({ format: 'date-time' })
  joinedAt!: string;

  @ApiProperty()
  isOwner!: boolean;
}

export class GroupSummaryDto {
  @ApiProperty({ format: 'uuid' })
  id!: string;

  @ApiProperty({ example: 'Housemates' })
  name!: string;

  @ApiProperty({ example: 'GRP-7KQ2', pattern: '^GRP-[A-HJ-NP-Z2-9]{4}$' })
  code!: string;

  @ApiProperty({ format: 'uuid' })
  ownerId!: string;

  @ApiProperty({ description: 'The caller is the group owner.' })
  isOwner!: boolean;

  @ApiProperty({ minimum: 1, maximum: MAX_GROUP_MEMBERS })
  memberCount!: number;

  @ApiProperty({ format: 'date-time', description: 'When the caller joined.' })
  joinedAt!: string;
}

export class GroupListDto {
  @ApiProperty({ type: () => [GroupSummaryDto], description: 'At most 5 (BR-GRP-01).' })
  items!: GroupSummaryDto[];

  @ApiProperty({ type: String, nullable: true, description: 'Always null.' })
  nextCursor!: string | null;
}

export class GroupDto extends GroupSummaryDto {
  @ApiProperty({ example: MAX_GROUP_MEMBERS })
  maxMembers!: number;

  @ApiProperty({ format: 'date-time' })
  codeCreatedAt!: string;

  @ApiProperty({ type: () => [GroupMemberDto], description: 'Ordered by joinedAt.' })
  members!: GroupMemberDto[];

  @ApiProperty({
    type: Number,
    nullable: true,
    description: 'Pending join requests; null unless the caller is the owner.',
  })
  pendingRequestCount!: number | null;

  @ApiProperty({ format: 'date-time' })
  createdAt!: string;
}

export class CreateJoinRequestDto {
  @ApiProperty({ example: 'GRP-7KQ2', description: 'Group code (any case; GRP- optional).' })
  @IsString()
  @MaxLength(20)
  code!: string;
}

export class JoinRequestDto {
  @ApiProperty({ format: 'uuid' })
  id!: string;

  @ApiProperty({ format: 'uuid' })
  groupId!: string;

  @ApiProperty()
  groupName!: string;

  @ApiProperty({ type: () => UserSummaryDto, description: 'Who asked to join.' })
  user!: UserSummaryDto;

  @ApiProperty({ enum: JOIN_REQUEST_STATUSES })
  status!: JoinRequestStatus;

  @ApiProperty({ format: 'date-time' })
  createdAt!: string;

  @ApiProperty({ format: 'date-time', description: '7 days after createdAt (BR-GRP-03).' })
  expiresAt!: string;
}

export class JoinRequestPageDto {
  @ApiProperty({ type: () => [JoinRequestDto] })
  items!: JoinRequestDto[];

  @ApiProperty({ type: String, nullable: true })
  nextCursor!: string | null;
}

export class NoticeDto {
  @ApiProperty({ format: 'uuid' })
  id!: string;

  @ApiProperty({ enum: ['removed_from_group'] })
  kind!: 'removed_from_group';

  @ApiProperty({ example: 'Housemates' })
  groupName!: string;

  @ApiProperty({ example: 'You were removed from Housemates' })
  message!: string;

  @ApiProperty({ format: 'date-time' })
  createdAt!: string;
}

export class NoticeListDto {
  @ApiProperty({
    type: () => [NoticeDto],
    description: 'Each notice is returned once; reading the list consumes it (BR-GRP-05).',
  })
  items!: NoticeDto[];
}
