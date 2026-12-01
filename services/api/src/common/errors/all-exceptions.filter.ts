import { ArgumentsHost, Catch, ExceptionFilter, HttpException, Logger } from '@nestjs/common';
import { ThrottlerException } from '@nestjs/throttler';
import type { Response } from 'express';
import { AppError } from './app-error';
import { codeForStatus, defaultMessage, errorBody, ErrorBody } from './error-body';
import { ERROR_STATUS } from './error-codes';

/** Renders every error as {error:{code,message,details}} (TR-API-04). Never echoes bodies. */
@Catch()
export class AllExceptionsFilter implements ExceptionFilter {
  private readonly logger = new Logger('ExceptionFilter');

  catch(exception: unknown, host: ArgumentsHost): void {
    const res = host.switchToHttp().getResponse<Response>();
    const { status, body } = this.toBody(exception);
    if (status >= 500) {
      const err = exception instanceof Error ? exception : new Error(String(exception));
      this.logger.error(
        { err: { name: err.name, message: err.message, stack: err.stack } },
        'Unhandled error',
      );
    }
    if (res.headersSent) return;
    res.status(status).json(body);
  }

  toBody(exception: unknown): { status: number; body: ErrorBody } {
    if (exception instanceof AppError) {
      return {
        status: ERROR_STATUS[exception.code],
        body: errorBody(exception.code, exception.message, exception.details),
      };
    }
    if (exception instanceof ThrottlerException) {
      return { status: 429, body: errorBody('RATE_LIMITED', defaultMessage('RATE_LIMITED')) };
    }
    if (exception instanceof HttpException) {
      const status = exception.getStatus();
      const code = codeForStatus(status);
      const message = status >= 500 ? defaultMessage(code) : this.messageOf(exception, code);
      return { status, body: errorBody(code, message) };
    }
    const status = this.statusOfRaw(exception);
    const code = codeForStatus(status);
    return { status, body: errorBody(code, defaultMessage(code)) };
  }

  private messageOf(exception: HttpException, code: ReturnType<typeof codeForStatus>): string {
    const response = exception.getResponse();
    if (typeof response === 'string') return response;
    const message = (response as { message?: unknown }).message;
    if (typeof message === 'string') return message;
    return defaultMessage(code);
  }

  /** body-parser and other Express errors carry `status` / `statusCode`. */
  private statusOfRaw(exception: unknown): number {
    if (exception && typeof exception === 'object') {
      const s =
        (exception as { status?: unknown }).status ??
        (exception as { statusCode?: unknown }).statusCode;
      if (typeof s === 'number' && s >= 400 && s < 600) return s;
    }
    return 500;
  }
}
