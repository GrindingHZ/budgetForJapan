import { ERROR_STATUS, ErrorCode } from './error-codes';
import { ErrorDetails } from './app-error';

export interface ErrorBody {
  error: { code: ErrorCode; message: string; details: ErrorDetails };
}

export function errorBody(code: ErrorCode, message: string, details: ErrorDetails = {}): ErrorBody {
  return { error: { code, message, details } };
}

/** Maps a bare HTTP status (from Nest, Express or body-parser) to our code. */
export function codeForStatus(status: number): ErrorCode {
  switch (status) {
    case 400:
      return 'VALIDATION_FAILED';
    case 401:
      return 'UNAUTHENTICATED';
    case 403:
      return 'FORBIDDEN';
    case 404:
      return 'NOT_FOUND';
    case 410:
      return 'REQUEST_EXPIRED';
    case 413:
      return 'PAYLOAD_TOO_LARGE';
    case 426:
      return 'UPGRADE_REQUIRED';
    case 429:
      return 'RATE_LIMITED';
    case 503:
      return 'UPSTREAM_UNAVAILABLE';
    default:
      return status >= 400 && status < 500 ? 'VALIDATION_FAILED' : 'INTERNAL';
  }
}

export function statusForCode(code: ErrorCode): number {
  return ERROR_STATUS[code];
}

const DEFAULT_MESSAGES: Partial<Record<ErrorCode, string>> = {
  VALIDATION_FAILED: 'The request is not valid.',
  UNAUTHENTICATED: 'Sign in again.',
  FORBIDDEN: 'You cannot do this.',
  NOT_FOUND: 'Not found.',
  PAYLOAD_TOO_LARGE: 'The request body is too large.',
  RATE_LIMITED: 'Too many requests. Try again in a minute.',
  INTERNAL: 'Something went wrong.',
  UPSTREAM_UNAVAILABLE: 'A service is unavailable. Try again later.',
  AI_UNAVAILABLE: 'The AI reader is unavailable. Try again later.',
};

export function defaultMessage(code: ErrorCode): string {
  return DEFAULT_MESSAGES[code] ?? code;
}
