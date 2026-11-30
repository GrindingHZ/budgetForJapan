import { Controller, Get } from '@nestjs/common';
import { ApiOkResponse, ApiOperation, ApiProperty, ApiResponse, ApiTags } from '@nestjs/swagger';
import { SkipThrottle } from '@nestjs/throttler';
import { DataSource } from 'typeorm';
import { Public } from '../../common/auth/auth.decorators';
import { ErrorResponseDto } from '../../common/dto/error-response.dto';
import { AppError } from '../../common/errors/app-error';

export class HealthDto {
  @ApiProperty({ enum: ['ok'] })
  status!: 'ok';

  @ApiProperty({ enum: ['ok'] })
  db!: 'ok';
}

@ApiTags('health')
@Controller('health')
export class HealthController {
  constructor(private readonly dataSource: DataSource) {}

  @Get()
  @Public()
  @SkipThrottle()
  @ApiOperation({ operationId: 'health', summary: 'Liveness and database check (no auth)' })
  @ApiOkResponse({ type: HealthDto })
  @ApiResponse({ status: 503, description: 'UPSTREAM_UNAVAILABLE', type: ErrorResponseDto })
  async health(): Promise<HealthDto> {
    try {
      if (!this.dataSource.isInitialized) throw new Error('not connected');
      await this.dataSource.query('SELECT 1');
    } catch {
      throw new AppError('UPSTREAM_UNAVAILABLE', 'Database is unavailable.');
    }
    return { status: 'ok', db: 'ok' };
  }
}
