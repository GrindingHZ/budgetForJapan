import { HttpException } from '@nestjs/common';
import { ERROR_STATUS, ErrorCode } from './error-codes';

export type ErrorDetails = Record<string, unknown>;

/** The one exception type services throw. Rendered as {error:{code,message,details}}. */
export class AppError extends HttpException {
  constructor(
    readonly code: ErrorCode,
    message: string,
    readonly details: ErrorDetails = {},
  ) {
    super({ code, message, details }, ERROR_STATUS[code]);
  }

  static notFound(what = 'Resource'): AppError {
    return new AppError('NOT_FOUND', `${what} not found.`);
  }

  static validation(message: string, details: ErrorDetails = {}): AppError {
    return new AppError('VALIDATION_FAILED', message, details);
  }

  static unauthenticated(message = 'Sign in again.'): AppError {
    return new AppError('UNAUTHENTICATED', message);
  }
}
