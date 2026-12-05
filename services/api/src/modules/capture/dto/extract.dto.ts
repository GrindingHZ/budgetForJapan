import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { Type } from 'class-transformer';
import {
  ArrayMaxSize,
  ArrayMinSize,
  IsArray,
  IsISO8601,
  IsOptional,
  IsString,
  Length,
  Matches,
  MaxLength,
  ValidateNested,
} from 'class-validator';
import { COUNTERPARTY_KINDS, type CounterpartyKind } from '../../ai/ai.types';
import {
  CATEGORY_TYPES,
  CategoryType,
  DEFAULT_CATEGORIES,
} from '../../categories/categories.rules';
import {
  CAPTURE_EXTRACT_MAX_ITEMS,
  EXTRACT_APP_MAX,
  EXTRACT_CHANNEL_MAX,
  EXTRACT_ID_MAX,
  EXTRACT_ID_PATTERN,
  EXTRACT_TEXT_MAX,
  EXTRACT_TITLE_MAX,
  EXTRACTION_SOURCES,
  type ExtractionSource,
} from '../capture.rules';

export class ExtractItemDto {
  @ApiProperty({
    maxLength: EXTRACT_ID_MAX,
    example: '01938f2e-7c1a-7b3e-9d2f-1a2b3c4d5e6f',
    description: 'The waiting payment id on the phone; echoed in the result.',
  })
  @IsString()
  @Length(1, EXTRACT_ID_MAX)
  @Matches(EXTRACT_ID_PATTERN, { message: 'id may hold letters, digits, - and _ only' })
  id!: string;

  @ApiProperty({
    maxLength: EXTRACT_APP_MAX,
    example: 'my.com.tngdigital.ewallet',
    description: 'Package or app name that posted the notification.',
  })
  @IsString()
  @Length(1, EXTRACT_APP_MAX)
  app!: string;

  @ApiPropertyOptional({ type: String, nullable: true, maxLength: EXTRACT_TITLE_MAX })
  @IsOptional()
  @IsString()
  @MaxLength(EXTRACT_TITLE_MAX)
  title?: string | null;

  @ApiProperty({
    maxLength: EXTRACT_TEXT_MAX,
    example: 'RM 0.10 received from TANING MARIO for [ME]',
    description: "Notification text with the holder's own names replaced by [ME] (BR-AIX-02).",
  })
  @IsString()
  @Length(1, EXTRACT_TEXT_MAX)
  text!: string;

  @ApiPropertyOptional({ format: 'date-time', example: '2026-12-03T04:12:00.000Z' })
  @IsOptional()
  @IsISO8601({ strict: true })
  postedAt?: string;

  @ApiPropertyOptional({
    type: String,
    nullable: true,
    maxLength: EXTRACT_CHANNEL_MAX,
    example: 'promotions',
    description:
      "The notification's Android channel id; counts toward promotion channels (ADR 0025).",
  })
  @IsOptional()
  @IsString()
  @MaxLength(EXTRACT_CHANNEL_MAX)
  channel?: string | null;
}

export class ExtractRequestDto {
  @ApiProperty({
    type: () => [ExtractItemDto],
    minItems: 1,
    maxItems: CAPTURE_EXTRACT_MAX_ITEMS,
    description:
      'Notifications captured while signed in (BR-AIX-01). Not logged; only masked skeletons are kept (ADR 0025).',
  })
  @IsArray()
  @ArrayMinSize(1)
  @ArrayMaxSize(CAPTURE_EXTRACT_MAX_ITEMS)
  @ValidateNested({ each: true })
  @Type(() => ExtractItemDto)
  items!: ExtractItemDto[];
}

export class ExtractionDto {
  @ApiProperty()
  id!: string;

  @ApiProperty({ description: 'False for promotions, OTPs, balance and other non-payments.' })
  isPayment!: boolean;

  @ApiProperty({ enum: CATEGORY_TYPES, enumName: 'PaymentType', nullable: true })
  type!: CategoryType | null;

  @ApiProperty({ type: 'integer', nullable: true, minimum: 0, example: 10 })
  amountSen!: number | null;

  @ApiProperty({
    type: String,
    nullable: true,
    example: 'MYR',
    description: 'MYR when there is an amount, else null.',
  })
  currency!: string | null;

  @ApiProperty({
    type: String,
    nullable: true,
    example: 'TANING MARIO',
    description: 'The other side; never the holder ([ME]).',
  })
  counterparty!: string | null;

  @ApiProperty({ enum: COUNTERPARTY_KINDS, enumName: 'CounterpartyKind' })
  counterpartyKind!: CounterpartyKind;

  @ApiProperty({
    type: String,
    nullable: true,
    enum: DEFAULT_CATEGORIES.map((c) => c.id),
    description: 'A default category id of `type`, or null (BR-AIX-03).',
  })
  categoryId!: string | null;

  @ApiProperty({ minimum: 0, maximum: 1, example: 0.9 })
  confidence!: number;

  @ApiProperty({
    enum: EXTRACTION_SOURCES,
    enumName: 'ExtractionSource',
    example: 'ai',
    description: 'template: answered by a learned template without an AI call (ADR 0025).',
  })
  source!: ExtractionSource;

  @ApiProperty({
    type: String,
    nullable: true,
    example: '3f0c9a7d1b2e4c5f8a6b7c8d9e0f1a2b3c4d5e6f7a8b9c0d1e2f3a4b5c6d7e8f',
    description:
      'The template that answered or was learned from this reading, for POST /v1/capture/feedback; null when none.',
  })
  templateId!: string | null;
}

export class ExtractResponseDto {
  @ApiProperty({ example: 'claude-haiku-5-5' })
  model!: string;

  @ApiProperty({
    type: () => [ExtractionDto],
    description:
      'At most one per sent id. A missing id got no answer (AI unavailable or over the daily quota); the phone retries it.',
  })
  results!: ExtractionDto[];
}
