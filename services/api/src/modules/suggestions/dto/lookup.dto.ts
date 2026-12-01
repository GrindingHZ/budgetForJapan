import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { Type } from 'class-transformer';
import {
  ArrayMaxSize,
  ArrayMinSize,
  IsArray,
  IsIn,
  IsString,
  Matches,
  MaxLength,
  ValidateNested,
} from 'class-validator';
import { CATEGORY_TYPES, CategoryType } from '../../categories/categories.rules';
import {
  COUNTERPARTY_KEY_MAX,
  COUNTERPARTY_KEY_PATTERN,
  LOOKUP_MAX_ITEMS,
} from '../suggestions.rules';

export class LookupItemDto {
  @ApiProperty({
    maxLength: COUNTERPARTY_KEY_MAX,
    example: 'jaya grocer',
    description:
      'Business counterparty key (BR-KEY-01): lower case, single spaces, no punctuation but &.',
  })
  @IsString()
  @MaxLength(COUNTERPARTY_KEY_MAX)
  @Matches(COUNTERPARTY_KEY_PATTERN, { message: 'key must be a counterparty key (BR-KEY-01)' })
  key!: string;

  @ApiProperty({ enum: CATEGORY_TYPES, enumName: 'PaymentType' })
  @IsIn(CATEGORY_TYPES)
  type!: CategoryType;
}

export class LookupRequestDto {
  @ApiProperty({
    type: () => [LookupItemDto],
    minItems: 1,
    maxItems: LOOKUP_MAX_ITEMS,
    description: 'Business keys only (BR-KEY-03); persons and unknown classes are never sent.',
  })
  @IsArray()
  @ArrayMinSize(1)
  @ArrayMaxSize(LOOKUP_MAX_ITEMS)
  @ValidateNested({ each: true })
  @Type(() => LookupItemDto)
  items!: LookupItemDto[];
}

export class CrowdChipDto {
  @ApiProperty({ example: 'food' })
  canonicalId!: string;

  @ApiProperty({ minimum: 0, maximum: 1, example: 0.4, description: 'votes / voters' })
  share!: number;
}

export class CrowdLookupDto {
  @ApiPropertyOptional({
    type: String,
    nullable: true,
    example: 'food',
    description:
      'Set with >= 5 voters and a top share >= 70% ("Most people pick this", BR-CRD-02).',
  })
  pickedCanonicalId?: string | null;

  @ApiProperty({ example: 6 })
  voters!: number;

  @ApiProperty({
    type: () => [CrowdChipDto],
    description: 'Other categories with share >= 30%, highest first, at most 3.',
  })
  chips!: CrowdChipDto[];
}

export class AiGuessDto {
  @ApiProperty({ example: 'groceries' })
  canonicalId!: string;

  @ApiProperty({
    minimum: 0.5,
    maximum: 1,
    example: 0.62,
    description: 'Always a "Suggested" chip, never picked (BR-AIG-03/04).',
  })
  confidence!: number;
}

export class LookupResultDto {
  @ApiProperty({ example: 'jaya grocer' })
  key!: string;

  @ApiProperty({ enum: CATEGORY_TYPES, enumName: 'PaymentType' })
  type!: CategoryType;

  @ApiProperty({
    type: () => CrowdLookupDto,
    nullable: true,
    description: 'null when nobody voted for this key and type yet.',
  })
  crowd!: CrowdLookupDto | null;

  @ApiProperty({
    type: () => AiGuessDto,
    nullable: true,
    description:
      'Only when the crowd picked nothing (BR-AIG-01); null below 0.5, on AI failure or no answer.',
  })
  ai!: AiGuessDto | null;
}

export class LookupResponseDto {
  @ApiProperty({
    type: () => [LookupResultDto],
    description: 'One per distinct item, request order.',
  })
  results!: LookupResultDto[];
}
