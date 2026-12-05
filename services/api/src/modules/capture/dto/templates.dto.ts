import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { Type } from 'class-transformer';
import {
  ArrayMaxSize,
  ArrayMinSize,
  IsArray,
  IsBoolean,
  IsISO8601,
  IsOptional,
  IsString,
  Matches,
  ValidateNested,
} from 'class-validator';
import { COUNTERPARTY_KINDS, type CounterpartyKind } from '../../ai/ai.types';
import {
  CATEGORY_TYPES,
  CategoryType,
  DEFAULT_CATEGORIES,
} from '../../categories/categories.rules';
import { CAPTURE_FEEDBACK_MAX_ITEMS, TEMPLATE_ID_PATTERN } from '../capture.rules';

const TEMPLATE_ID_EXAMPLE = '3f0c9a7d1b2e4c5f8a6b7c8d9e0f1a2b3c4d5e6f7a8b9c0d1e2f3a4b5c6d7e8f';

export class TemplatesQueryDto {
  @ApiPropertyOptional({
    format: 'date-time',
    example: '2026-12-05T04:00:00.000Z',
    description:
      'The serverTime of the previous call. Without it: every trusted template and no rejected ones.',
  })
  @IsOptional()
  @IsISO8601({ strict: true })
  since?: string;
}

export const PUBLISHED_STATUSES = ['trusted', 'rejected'] as const;

export class CaptureTemplateDto {
  @ApiProperty({ example: TEMPLATE_ID_EXAMPLE, description: 'sha256 hex (ADR 0025).' })
  id!: string;

  @ApiProperty({ example: 'my.com.tngdigital.ewallet' })
  app!: string;

  @ApiProperty({
    example: "touch 'n go ewallet",
    description: 'Title skeleton: lower case, {CP}, {AMT} and {N} tokens.',
  })
  title!: string;

  @ApiProperty({ example: '{AMT} received from {CP} for [me]', description: 'Text skeleton.' })
  body!: string;

  @ApiProperty({
    enum: PUBLISHED_STATUSES,
    enumName: 'CaptureTemplateStatus',
    example: 'trusted',
    description: 'rejected: drop the template on the phone.',
  })
  status!: (typeof PUBLISHED_STATUSES)[number];

  @ApiProperty()
  isPayment!: boolean;

  @ApiProperty({ enum: CATEGORY_TYPES, enumName: 'PaymentType', nullable: true })
  type!: CategoryType | null;

  @ApiProperty({ enum: COUNTERPARTY_KINDS, enumName: 'CounterpartyKind' })
  counterpartyKind!: CounterpartyKind;

  @ApiProperty({
    type: String,
    nullable: true,
    enum: DEFAULT_CATEGORIES.map((c) => c.id),
    example: null,
  })
  categoryId!: string | null;

  @ApiProperty({
    type: 'integer',
    nullable: true,
    minimum: 0,
    example: 0,
    description: 'Which {AMT} is the payment: those of the text first, then of the title.',
  })
  amountIndex!: number | null;

  @ApiProperty({ format: 'date-time', example: '2026-12-05T04:12:00.000Z' })
  updatedAt!: string;
}

export class PromoChannelDto {
  @ApiProperty({ example: 'my.com.tngdigital.ewallet' })
  app!: string;

  @ApiProperty({ example: 'promotions' })
  channel!: string;
}

export class CaptureTemplatesResponseDto {
  @ApiProperty({
    format: 'date-time',
    example: '2026-12-05T04:15:00.000Z',
    description: 'Send as `since` next time.',
  })
  serverTime!: string;

  @ApiProperty({ type: () => [CaptureTemplateDto] })
  templates!: CaptureTemplateDto[];

  @ApiProperty({
    type: () => [PromoChannelDto],
    description: 'The full list every call: 5 or more non-payment templates and no payment one.',
  })
  promoChannels!: PromoChannelDto[];
}

export class FeedbackItemDto {
  @ApiProperty({ example: TEMPLATE_ID_EXAMPLE, description: 'A templateId from extract.' })
  @IsString()
  @Matches(TEMPLATE_ID_PATTERN, { message: 'templateId must be 64 lower-case hex characters' })
  templateId!: string;

  @ApiProperty({
    example: false,
    description: 'true: the user saved the card; false: "Not a payment".',
  })
  @IsBoolean()
  isPayment!: boolean;
}

export class FeedbackRequestDto {
  @ApiProperty({
    type: () => [FeedbackItemDto],
    minItems: 1,
    maxItems: CAPTURE_FEEDBACK_MAX_ITEMS,
    description: 'Unknown template ids are ignored; the latest vote of a user counts.',
  })
  @IsArray()
  @ArrayMinSize(1)
  @ArrayMaxSize(CAPTURE_FEEDBACK_MAX_ITEMS)
  @ValidateNested({ each: true })
  @Type(() => FeedbackItemDto)
  items!: FeedbackItemDto[];
}
