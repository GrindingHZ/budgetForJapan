import { ApiProperty } from '@nestjs/swagger';
import { Matches } from 'class-validator';
import { SUMMARY_SOURCES, SummarySource } from '../entities/insight.entity';

export const MONTH_PARAM_PATTERN = /^\d{4}-(0[1-9]|1[0-2])$/;

export class InsightMonthParamDto {
  @ApiProperty({ example: '2026-11', description: 'YYYY-MM (MYT).' })
  @Matches(MONTH_PARAM_PATTERN, { message: 'month must be YYYY-MM' })
  month!: string;
}

export class InsightFactDto {
  @ApiProperty({ example: 'F03', description: 'F01–F11 (spec 9.1).' })
  id!: string;

  @ApiProperty({ example: 2, description: 'Lower is more important (template order).' })
  priority!: number;

  @ApiProperty({
    example: 'Food is up from the average of recent months: RM 812.40 against RM 590.10 (38% more)',
  })
  text!: string;

  @ApiProperty({
    type: [String],
    example: ['RM 812.40', 'RM 590.10', '38%'],
    description: 'Every value of the line exactly as shown (TR-AI-13).',
  })
  display!: string[];
}

export class InsightListItemDto {
  @ApiProperty({ example: '2026-11' })
  month!: string;

  @ApiProperty({ example: 'November 2026' })
  monthLabel!: string;

  @ApiProperty({
    enum: SUMMARY_SOURCES,
    enumName: 'InsightSummarySource',
    description: 'ai = written by AI from the facts; template = plain fallback (BR-INS-04).',
  })
  summarySource!: SummarySource;

  @ApiProperty({ example: '2026-11-30T16:30:00.000Z' })
  writtenAt!: string;
}

export class InsightListDto {
  @ApiProperty({ type: () => [InsightListItemDto], description: 'Newest month first.' })
  items!: InsightListItemDto[];

  @ApiProperty({ type: String, nullable: true })
  nextCursor!: string | null;
}

export class InsightDto extends InsightListItemDto {
  @ApiProperty({ description: 'Stored when the insight was made (BR-INS-06).' })
  summary!: string;

  @ApiProperty({
    description:
      'true when the user changed payments (or categories, shop/person settings, targets) ' +
      'after the summary was written and a live fact now differs from the facts it was ' +
      'written from: show "Written before later changes" (BR-INS-06).',
  })
  changedSinceWritten!: boolean;

  @ApiProperty({
    type: () => [InsightFactDto],
    description: 'Facts recalculated now from the current payments, priority order (BR-INS-05).',
  })
  facts!: InsightFactDto[];
}

export class GenerateInsightsResultDto {
  @ApiProperty({ example: '2026-11' })
  month!: string;

  @ApiProperty({ description: 'Users with at least one counted payment in the month.' })
  users!: number;

  @ApiProperty({ description: 'Users that already had an insight (not regenerated).' })
  skipped!: number;

  @ApiProperty()
  written!: number;

  @ApiProperty({ description: 'Summaries written by AI that passed validation.' })
  ai!: number;

  @ApiProperty({ description: 'Template summaries (AI failed twice, BR-INS-04).' })
  template!: number;

  @ApiProperty()
  failed!: number;
}
