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

export class PostPhotoUploadHeadersDto {
  @ApiProperty({ enum: POST_PHOTO_CONTENT_TYPES, description: 'Must match contentType.' })
  'Content-Type'!: string;
}

export class PostPhotoUploadDto {
  @ApiProperty({
    example: 'posts/0193f6b2-…/0193f6b3-….jpg',
    description:
      'After the upload, send as photoKey with POST /v1/posts (post photo) or PUT /v1/me/avatar (profile photo).',
  })
  key!: string;

  @ApiProperty({ description: 'PUT the raw file bytes here (no multipart).' })
  url!: string;

  @ApiProperty({ enum: ['PUT'] })
  method!: 'PUT';

  @ApiProperty({
    type: PostPhotoUploadHeadersDto,
    description: 'Send exactly these headers with the PUT; the signature covers them.',
  })
  headers!: PostPhotoUploadHeadersDto;

  @ApiProperty({ format: 'date-time', description: '15 minutes from now (TR-MED-01).' })
  expiresAt!: string;
}
