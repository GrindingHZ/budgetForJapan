import { applyDecorators } from '@nestjs/common';
import { ApiBearerAuth, ApiHeader, ApiResponse, ApiSecurity } from '@nestjs/swagger';
import { ErrorResponseDto } from './error-response.dto';

/** Standard headers and error responses of every authenticated /v1 endpoint. */
export function ApiAuthed() {
  return applyDecorators(
    ApiBearerAuth('clerk'),
    ApiSecurity('devUser'),
    ApiResponse({ status: 401, description: 'UNAUTHENTICATED', type: ErrorResponseDto }),
    ApiResponse({ status: 429, description: 'RATE_LIMITED', type: ErrorResponseDto }),
    ApiAppHeaders(),
  );
}

export function ApiAppHeaders() {
  return applyDecorators(
    ApiHeader({
      name: 'X-App-Version',
      required: false,
      description: 'App versionCode (TR-NET-08).',
    }),
    ApiHeader({ name: 'X-App-Env', required: false, description: 'App ENV_NAME (TR-NET-08).' }),
    ApiResponse({
      status: 400,
      description: 'VALIDATION_FAILED, WRONG_ENVIRONMENT',
      type: ErrorResponseDto,
    }),
    ApiResponse({ status: 426, description: 'UPGRADE_REQUIRED', type: ErrorResponseDto }),
  );
}

export function ApiErrors(...statuses: { status: number; codes: string }[]) {
  return applyDecorators(
    ...statuses.map((s) =>
      ApiResponse({ status: s.status, description: s.codes, type: ErrorResponseDto }),
    ),
  );
}
