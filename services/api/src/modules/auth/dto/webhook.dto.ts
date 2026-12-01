import { ApiProperty } from '@nestjs/swagger';

export class WebhookResultDto {
  @ApiProperty({ enum: ['upserted', 'deletion_started', 'ignored'] })
  result!: 'upserted' | 'deletion_started' | 'ignored';
}
