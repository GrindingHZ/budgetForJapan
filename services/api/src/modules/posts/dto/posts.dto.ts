import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { Type } from 'class-transformer';
import {
  ArrayMaxSize,
  IsArray,
  IsBoolean,
  IsIn,
  IsOptional,
  IsString,
  IsUUID,
  MaxLength,
  ValidateNested,
} from 'class-validator';
import { UserSummaryDto } from '../../users/dto/me.dto';
import { PageQueryDto } from '../../../common/pagination/cursor';
import {
  CAPTION_MAX,
  MY_POST_STATES,
  MyPostState,
  REACTION_KIND_LIST,
  ReactionKindName,
} from '../posts.rules';

export class PostAudienceDto {
  @ApiProperty({ description: 'Share with friends (checked each time the feed loads).' })
  @IsBoolean()
  friends!: boolean;

  @ApiProperty({
    type: [String],
    format: 'uuid',
    maxItems: 5,
    description: 'Groups you are in. At least one audience is required (BR-PST-04).',
  })
  @IsArray()
  @ArrayMaxSize(5)
  @IsUUID('all', { each: true })
  groupIds!: string[];
}

export class CreatePostDto {
  @ApiProperty({ format: 'uuid', description: 'UUID v7 chosen by the app (TR-API-02).' })
  @IsUUID('all')
  id!: string;

  @ApiProperty({ format: 'uuid', description: 'A saved payment already synced to the server.' })
  @IsUUID('all')
  paymentId!: string;

  @ApiPropertyOptional({ type: String, nullable: true, maxLength: CAPTION_MAX })
  @IsOptional()
  @IsString()
  @MaxLength(CAPTION_MAX)
  caption?: string | null;

  @ApiPropertyOptional({
    type: String,
    nullable: true,
    description: 'key from POST /v1/media/post-photo, after the upload.',
  })
  @IsOptional()
  @IsString()
  @MaxLength(200)
  photoKey?: string | null;

  @ApiProperty({ type: () => PostAudienceDto })
  @ValidateNested()
  @Type(() => PostAudienceDto)
  audience!: PostAudienceDto;
}

export class ReactionCountsDto {
  @ApiProperty() like!: number;
  @ApiProperty() wow!: number;
  @ApiProperty() same!: number;
  @ApiProperty() ouch!: number;
  @ApiProperty() smart!: number;
}

export class PostDto {
  @ApiProperty({ format: 'uuid' })
  id!: string;

  @ApiProperty({ type: () => UserSummaryDto })
  author!: UserSummaryDto;

  @ApiProperty({ description: 'The caller wrote this post.' })
  isMine!: boolean;

  @ApiProperty({
    type: String,
    format: 'uuid',
    nullable: true,
    description: 'The payment it was made from; only for the author, null once purged.',
  })
  paymentId!: string | null;

  @ApiProperty({ example: '12.50', description: 'Exact amount (BR-PST-02).' })
  amount!: string;

  @ApiProperty({ example: 'MYR' })
  currency!: string;

  @ApiProperty({ enum: ['spent', 'received'] })
  type!: 'spent' | 'received';

  @ApiProperty({ example: 'ZUS Coffee' })
  counterpartyName!: string;

  @ApiProperty({ type: String, nullable: true, description: 'Null = Uncategorized.' })
  categoryName!: string | null;

  @ApiProperty({ type: String, nullable: true, example: 'food' })
  categoryCanonicalId!: string | null;

  @ApiProperty({ type: String, nullable: true, example: '#E5483B' })
  colorHex!: string | null;

  @ApiProperty({ format: 'date', example: '2026-11-30', description: 'Payment date in MYT.' })
  paidOn!: string;

  @ApiProperty({ type: String, nullable: true })
  caption!: string | null;

  @ApiProperty({
    type: String,
    nullable: true,
    description: 'Pre-signed GET, valid 60 minutes (TR-FED-02).',
  })
  photoUrl!: string | null;

  @ApiProperty({
    type: () => PostAudienceDto,
    nullable: true,
    description: 'Only for the author.',
  })
  audience!: PostAudienceDto | null;

  @ApiProperty({ type: () => ReactionCountsDto })
  reactions!: ReactionCountsDto;

  @ApiProperty({ enum: REACTION_KIND_LIST, nullable: true, type: String })
  myReaction!: ReactionKindName | null;

  @ApiProperty({ format: 'date-time' })
  createdAt!: string;

  @ApiProperty({
    format: 'date-time',
    description:
      'createdAt + 24 h: until then others see the post; after it only the author (archive).',
  })
  visibleUntil!: string;
}

export class FeedPageDto {
  @ApiProperty({ type: () => [PostDto], description: 'Newest first, each post once.' })
  items!: PostDto[];

  @ApiProperty({ type: String, nullable: true })
  nextCursor!: string | null;
}

export class PutReactionDto {
  @ApiProperty({ enum: REACTION_KIND_LIST })
  @IsIn(REACTION_KIND_LIST)
  kind!: ReactionKindName;
}

export class ReactionStateDto {
  @ApiProperty({ format: 'uuid' })
  postId!: string;

  @ApiProperty({ type: () => ReactionCountsDto })
  reactions!: ReactionCountsDto;

  @ApiProperty({ enum: REACTION_KIND_LIST, nullable: true, type: String })
  myReaction!: ReactionKindName | null;
}

export class ReactorDto {
  @ApiProperty({ type: () => UserSummaryDto })
  user!: UserSummaryDto;

  @ApiProperty({ enum: REACTION_KIND_LIST })
  kind!: ReactionKindName;

  @ApiProperty({ format: 'date-time' })
  reactedAt!: string;
}

export class ReactorPageDto {
  @ApiProperty({ type: () => [ReactorDto], description: 'Newest first (author only, BR-REA-02).' })
  items!: ReactorDto[];

  @ApiProperty({ type: String, nullable: true })
  nextCursor!: string | null;
}

export class MyPostsQueryDto extends PageQueryDto {
  @ApiPropertyOptional({
    enum: MY_POST_STATES,
    default: 'live',
    description: 'live = under 24 hours (others still see them); archived = older.',
  })
  @IsOptional()
  @IsIn(MY_POST_STATES)
  state?: MyPostState;
}
