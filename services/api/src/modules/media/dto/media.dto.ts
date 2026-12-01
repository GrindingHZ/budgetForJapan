import { ApiProperty } from '@nestjs/swagger';
import { Type } from 'class-transformer';
import { IsIn, IsInt, Min } from 'class-validator';
import { POST_PHOTO_CONTENT_TYPES, POST_PHOTO_MAX_BYTES } from '../media.rules';

export class CreatePostPhotoUploadDto {
  @ApiProperty({ enum: POST_PHOTO_CONTENT_TYPES, description: 'JPEG or PNG (BR-PST-03).' })
  @IsIn(POST_PHOTO_CONTENT_TYPES)
  contentType!: string;

  @ApiProperty({ minimum: 1, maximum: POST_PHOTO_MAX_BYTES, description: 'File size in bytes.' })
  @Type(() => Number)
  @IsInt()
  @Min(1)
  sizeBytes!: number;
}

export class PostPhotoUploadDto {
  @ApiProperty({
    example: 'posts/0193f6b2-…/0193f6b3-….jpg',
    description: 'Send as photoKey with POST /v1/posts after the upload.',
  })
  key!: string;

  @ApiProperty({ description: 'POST multipart/form-data here: the fields, then the file.' })
  url!: string;

  @ApiProperty({
    type: 'object',
    additionalProperties: { type: 'string' },
    description: 'Form fields to send unchanged before the "file" part.',
  })
  fields!: Record<string, string>;

  @ApiProperty({ format: 'date-time', description: '15 minutes from now (TR-MED-01).' })
  expiresAt!: string;

  @ApiProperty({ example: POST_PHOTO_MAX_BYTES })
  maxBytes!: number;
}
