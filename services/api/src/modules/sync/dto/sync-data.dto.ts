import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import {
  IsBoolean,
  IsIn,
  IsInt,
  IsISO8601,
  IsOptional,
  IsString,
  Matches,
  Max,
  MaxLength,
  Min,
  MinLength,
} from 'class-validator';
import { BUCKETS, CATEGORY_TYPES } from '../../categories/categories.rules';
import {
  CAPTURE_FORMATS,
  COUNTERPARTY_CLASSES,
  PAYMENT_SOURCES,
  PAYMENT_TYPES,
} from '../../payments/payments.rules';
import { OVERRIDE_CLASSES } from '../entities/counterparty-override.entity';

/** Payment fields (spec 12.6 example). Unknown fields are stripped; TR-SYN-12 checks follow. */
export class PaymentSyncDataDto {
  @ApiProperty({ example: '12.50', description: 'Exact decimal string, 2 places, > 0.' })
  @IsString()
  @MaxLength(20)
  amount!: string;

  @ApiProperty({ enum: ['MYR'], example: 'MYR' })
  @IsString()
  currency!: string;

  @ApiProperty({ enum: PAYMENT_TYPES })
  @IsIn(PAYMENT_TYPES)
  type!: (typeof PAYMENT_TYPES)[number];

  @ApiProperty()
  @IsBoolean()
  ownTransfer!: boolean;

  @ApiProperty({ maxLength: 120, example: 'Jaya Grocer' })
  @IsString()
  @MaxLength(1000)
  counterpartyName!: string;

  @ApiProperty({ maxLength: 120, example: 'jaya grocer' })
  @IsString()
  @MaxLength(1000)
  counterpartyKey!: string;

  @ApiProperty({ enum: COUNTERPARTY_CLASSES })
  @IsIn(COUNTERPARTY_CLASSES)
  counterpartyClass!: (typeof COUNTERPARTY_CLASSES)[number];

  @ApiPropertyOptional({ type: String, nullable: true, example: 'groceries' })
  @IsOptional()
  @IsString()
  @MaxLength(120)
  categoryId?: string | null;

  @ApiPropertyOptional({ type: String, nullable: true, maxLength: 500 })
  @IsOptional()
  @IsString()
  @MaxLength(5000)
  note?: string | null;

  @ApiProperty({ format: 'date-time' })
  @IsISO8601({ strict: true })
  paidAt!: string;

  @ApiProperty({ enum: PAYMENT_SOURCES })
  @IsIn(PAYMENT_SOURCES)
  source!: (typeof PAYMENT_SOURCES)[number];

  @ApiPropertyOptional({ type: String, nullable: true, example: 'com.maybank2u.life' })
  @IsOptional()
  @IsString()
  @MaxLength(255)
  sourcePackage?: string | null;

  @ApiPropertyOptional({
    type: String,
    nullable: true,
    maxLength: 4000,
    description: 'Owner only (BR-PRV-03).',
  })
  @IsOptional()
  @IsString()
  @MaxLength(100000)
  rawNotificationText?: string | null;

  @ApiPropertyOptional({ type: String, nullable: true })
  @IsOptional()
  @IsString()
  @MaxLength(500)
  notificationKey?: string | null;

  @ApiProperty()
  @IsString()
  @MinLength(1)
  @MaxLength(200)
  dedupKey!: string;

  @ApiProperty({ enum: CAPTURE_FORMATS })
  @IsIn(CAPTURE_FORMATS)
  captureFormat!: (typeof CAPTURE_FORMATS)[number];

  @ApiProperty()
  @IsBoolean()
  edited!: boolean;

  @ApiProperty()
  @IsBoolean()
  hiddenFromLeaderboards!: boolean;

  @ApiPropertyOptional({ format: 'date-time', description: 'Ignored by the server.' })
  @IsOptional()
  @IsISO8601()
  createdAt?: string;
}

export class CategorySyncDataDto {
  @ApiProperty({ minLength: 1, maxLength: 30, example: 'Food & Dining' })
  @IsString()
  @MaxLength(100)
  name!: string;

  @ApiProperty({ enum: CATEGORY_TYPES })
  @IsIn(CATEGORY_TYPES)
  type!: (typeof CATEGORY_TYPES)[number];

  @ApiPropertyOptional({ enum: BUCKETS, nullable: true, description: 'Spent categories only.' })
  @IsOptional()
  @IsIn(BUCKETS)
  bucket?: (typeof BUCKETS)[number] | null;

  @ApiProperty({ description: 'Received categories only (BR-CAT-03).' })
  @IsBoolean()
  countsAsIncome!: boolean;

  @ApiPropertyOptional({
    type: String,
    nullable: true,
    description: '"Works like…" default id (BR-CAT-04).',
  })
  @IsOptional()
  @IsString()
  @MaxLength(40)
  canonicalId?: string | null;

  @ApiProperty({ example: '#E5483B' })
  @IsString()
  @Matches(/^#[0-9A-Fa-f]{6}$/)
  colorHex!: string;

  @ApiPropertyOptional({ description: 'Derived by the server from the id; ignored.' })
  @IsOptional()
  @IsBoolean()
  isDefault?: boolean;

  @ApiProperty()
  @IsBoolean()
  archived!: boolean;

  @ApiProperty()
  @IsInt()
  @Min(0)
  @Max(100000)
  sortOrder!: number;
}

export class PlanTargetsSyncDataDto {
  @ApiProperty({ minimum: 0, maximum: 100, example: 50 })
  @IsInt()
  needsPct!: number;

  @ApiProperty({ minimum: 0, maximum: 100, example: 30 })
  @IsInt()
  wantsPct!: number;

  @ApiProperty({ minimum: 0, maximum: 100, example: 20 })
  @IsInt()
  savingsPct!: number;
}

export class MyAccountSyncDataDto {
  @ApiProperty({ example: 'tng ewallet' })
  @IsString()
  @MinLength(1)
  @MaxLength(120)
  counterpartyKey!: string;

  @ApiProperty({ example: 'TNG EWALLET' })
  @IsString()
  @MinLength(1)
  @MaxLength(120)
  label!: string;
}

export class CounterpartyOverrideSyncDataDto {
  @ApiPropertyOptional({ description: 'Must equal the change id when sent.' })
  @IsOptional()
  @IsString()
  @MaxLength(120)
  counterpartyKey?: string;

  @ApiProperty({ enum: OVERRIDE_CLASSES })
  @IsIn(OVERRIDE_CLASSES)
  class!: (typeof OVERRIDE_CLASSES)[number];
}
