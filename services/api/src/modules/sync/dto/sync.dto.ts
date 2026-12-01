import { ApiExtraModels, ApiProperty, ApiPropertyOptional, getSchemaPath } from '@nestjs/swagger';
import { Type } from 'class-transformer';
import {
  ArrayMaxSize,
  IsArray,
  IsIn,
  IsInt,
  IsISO8601,
  IsObject,
  IsOptional,
  IsString,
  Matches,
  Max,
  MaxLength,
  Min,
  MinLength,
  ValidateNested,
} from 'class-validator';
import { ERROR_CODES } from '../../../common/errors/error-codes';
import { DEVICE_ID_PATTERN } from '../../devices/dto/device.dto';
import {
  CURSOR_PATTERN,
  PULL_MAX_LIMIT,
  PUSH_MAX_CHANGES,
  SYNC_ENTITIES,
  SYNC_OPS,
  SyncEntityName,
  SyncOp,
} from '../sync.rules';
import {
  CategorySyncDataDto,
  CounterpartyOverrideSyncDataDto,
  MyAccountSyncDataDto,
  PaymentSyncDataDto,
  PlanTargetsSyncDataDto,
} from './sync-data.dto';

const DATA_SCHEMAS = {
  oneOf: [
    { $ref: getSchemaPath(PaymentSyncDataDto) },
    { $ref: getSchemaPath(CategorySyncDataDto) },
    { $ref: getSchemaPath(PlanTargetsSyncDataDto) },
    { $ref: getSchemaPath(MyAccountSyncDataDto) },
    { $ref: getSchemaPath(CounterpartyOverrideSyncDataDto) },
  ],
};

@ApiExtraModels(
  PaymentSyncDataDto,
  CategorySyncDataDto,
  PlanTargetsSyncDataDto,
  MyAccountSyncDataDto,
  CounterpartyOverrideSyncDataDto,
)
export class SyncChangeDto {
  @ApiProperty({ enum: SYNC_ENTITIES, enumName: 'SyncEntity' })
  @IsIn(SYNC_ENTITIES)
  entity!: SyncEntityName;

  @ApiProperty({ enum: SYNC_OPS, enumName: 'SyncOp' })
  @IsIn(SYNC_OPS)
  op!: SyncOp;

  @ApiProperty({
    description:
      'Record id: UUID for payments and my accounts, slug or UUID for categories, "plan" for plan_targets, the counterparty key for overrides.',
  })
  @IsString()
  @MinLength(1)
  @MaxLength(120)
  id!: string;

  @ApiProperty({ format: 'date-time', description: 'Client time of the change (LWW, TR-SYN-10).' })
  @IsISO8601({ strict: true })
  updatedAt!: string;

  @ApiPropertyOptional({
    ...DATA_SCHEMAS,
    description: 'Record fields for upsert; omitted for delete.',
  })
  @IsOptional()
  @IsObject()
  data?: Record<string, unknown>;
}

export class SyncPushDto {
  @ApiProperty({ description: "The phone's device id (sync_state.deviceId)." })
  @Matches(DEVICE_ID_PATTERN)
  deviceId!: string;

  @ApiProperty({ type: () => [SyncChangeDto], maxItems: PUSH_MAX_CHANGES })
  @IsArray()
  @ArrayMaxSize(PUSH_MAX_CHANGES)
  @ValidateNested({ each: true })
  @Type(() => SyncChangeDto)
  changes!: SyncChangeDto[];
}

export class SyncRecordDto {
  @ApiProperty({ enum: SYNC_ENTITIES, enumName: 'SyncEntity' })
  entity!: SyncEntityName;

  @ApiProperty()
  id!: string;

  @ApiProperty({ format: 'date-time', description: 'Winning client updatedAt (after clamping).' })
  updatedAt!: string;

  @ApiProperty({ type: String, format: 'date-time', nullable: true, description: 'Tombstone.' })
  deletedAt!: string | null;

  @ApiProperty()
  version!: number;

  @ApiProperty({ description: 'change_seq of this version, as a decimal string.' })
  changeSeq!: string;

  @ApiProperty(DATA_SCHEMAS)
  data!: Record<string, unknown>;
}

export class SyncErrorDto {
  @ApiProperty({ enum: ERROR_CODES, enumName: 'ErrorCode' })
  code!: string;

  @ApiProperty()
  message!: string;

  @ApiProperty({ type: 'object', additionalProperties: true })
  details!: Record<string, unknown>;
}

export const SYNC_RESULT_STATUSES = ['applied', 'stale', 'rejected'] as const;
export type SyncResultStatus = (typeof SYNC_RESULT_STATUSES)[number];

export class SyncResultDto {
  @ApiProperty()
  id!: string;

  @ApiProperty({ enum: SYNC_ENTITIES, enumName: 'SyncEntity' })
  entity!: SyncEntityName;

  @ApiProperty({
    enum: SYNC_RESULT_STATUSES,
    enumName: 'SyncResultStatus',
    description:
      'applied: delete the outbox row. stale: overwrite the local row with `record`. rejected: keep the row and show `error` in Sync issues (TR-SYN-02).',
  })
  status!: SyncResultStatus;

  @ApiProperty({ type: Number, nullable: true, description: 'Server version after this push.' })
  serverVersion!: number | null;

  @ApiPropertyOptional({
    type: () => SyncRecordDto,
    nullable: true,
    description: 'Stored record (stale only).',
  })
  record?: SyncRecordDto | null;

  @ApiPropertyOptional({
    type: () => SyncErrorDto,
    nullable: true,
    description: 'Why (rejected only).',
  })
  error?: SyncErrorDto | null;
}

export class SyncPushResponseDto {
  @ApiProperty({ type: () => [SyncResultDto], description: 'One result per change, same order.' })
  results!: SyncResultDto[];
}

export class SyncPullQueryDto {
  @ApiPropertyOptional({
    description:
      'Opaque nextCursor of the previous pull (digits, optionally ".digits"); omit or "0" for a full pull. Store it as a string.',
    pattern: '^\\d{1,19}(\\.\\d{1,19})?$',
  })
  @IsOptional()
  @Matches(CURSOR_PATTERN)
  since?: string;

  @ApiPropertyOptional({ minimum: 1, maximum: PULL_MAX_LIMIT, default: PULL_MAX_LIMIT })
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(PULL_MAX_LIMIT)
  limit?: number;
}

export class SyncPullResponseDto {
  @ApiProperty({
    type: () => [SyncRecordDto],
    description: 'Ordered by changeSeq; tombstones included.',
  })
  changes!: SyncRecordDto[];

  @ApiProperty({
    description: 'Opaque cursor to save (as a string) and send as `since` next time.',
  })
  nextCursor!: string;

  @ApiProperty({ description: 'Pull again with nextCursor while true (TR-SYN-03).' })
  hasMore!: boolean;

  @ApiProperty({
    description:
      'True when `since` is older than the 90-day tombstone window (TR-SYN-06): discard the cursor and pull again from the start (no since). changes is empty.',
  })
  fullResync!: boolean;
}
