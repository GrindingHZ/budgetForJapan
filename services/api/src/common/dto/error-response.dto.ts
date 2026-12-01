import { ApiProperty } from '@nestjs/swagger';
import { ERROR_CODES } from '../errors/error-codes';

export class ErrorPayloadDto {
  @ApiProperty({ enum: ERROR_CODES, enumName: 'ErrorCode' })
  code!: string;

  @ApiProperty({ description: 'English text for logs and fallbacks. Apps map the code.' })
  message!: string;

  @ApiProperty({ type: 'object', additionalProperties: true })
  details!: Record<string, unknown>;
}

/** TR-API-04 error envelope. */
export class ErrorResponseDto {
  @ApiProperty({ type: () => ErrorPayloadDto })
  error!: ErrorPayloadDto;
}
