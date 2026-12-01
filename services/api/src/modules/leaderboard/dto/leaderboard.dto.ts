import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { IsIn, IsOptional, Matches } from 'class-validator';
import { UserSummaryDto } from '../../users/dto/me.dto';
import { LEADERBOARD_TABS } from '../leaderboard.rules';

export class LeaderboardQueryDto {
  @ApiPropertyOptional({ example: '2026-11', description: 'YYYY-MM (MYT); default this month.' })
  @IsOptional()
  @Matches(/^\d{4}-(0[1-9]|1[0-2])$/, { message: 'month must be YYYY-MM' })
  month?: string;

  @ApiPropertyOptional({
    enum: LEADERBOARD_TABS,
    default: 'total',
    description: 'total or a default Spent category id (BR-LB-05).',
  })
  @IsOptional()
  @IsIn(LEADERBOARD_TABS)
  tab?: string;
}

export class LeaderboardTabDto {
  @ApiProperty({ example: 'food' })
  id!: string;

  @ApiProperty({ example: 'Food' })
  name!: string;

  @ApiProperty({ type: String, nullable: true, example: '#E5483B' })
  colorHex!: string | null;
}

export class LeaderboardEntryDto {
  @ApiProperty({ type: () => UserSummaryDto })
  user!: UserSummaryDto;

  @ApiProperty({
    type: Number,
    nullable: true,
    description: '1, 1, 3 for ties; null = "No payments yet this month" (BR-LB-04).',
  })
  rank!: number | null;

  @ApiProperty()
  ranked!: boolean;

  @ApiProperty({ example: '812.40', description: 'Spent total for the tab (BR-LB-02).' })
  total!: string;

  @ApiProperty()
  isMe!: boolean;
}

export class LeaderboardDto {
  @ApiProperty({ format: 'uuid' })
  groupId!: string;

  @ApiProperty()
  groupName!: string;

  @ApiProperty({ example: '2026-11' })
  month!: string;

  @ApiProperty({ description: 'The current MYT month: totals are "so far" (BR-LB-01).' })
  isCurrentMonth!: boolean;

  @ApiProperty({ example: 'total' })
  tab!: string;

  @ApiProperty({ type: () => [LeaderboardTabDto], description: 'Total first, then categories.' })
  tabs!: LeaderboardTabDto[];

  @ApiProperty({
    type: () => [LeaderboardEntryDto],
    description: 'Ranked members (lowest first), then unranked members by name.',
  })
  entries!: LeaderboardEntryDto[];
}
