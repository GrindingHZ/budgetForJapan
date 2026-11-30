import {
  ArgumentsHost,
  BadRequestException,
  HttpException,
  NotFoundException,
} from '@nestjs/common';
import { ThrottlerException } from '@nestjs/throttler';
import { AllExceptionsFilter } from '../errors/all-exceptions.filter';
import { AppError } from '../errors/app-error';
import { codeForStatus, defaultMessage, statusForCode } from '../errors/error-body';
import { ERROR_STATUS } from '../errors/error-codes';
import { flattenValidationErrors } from '../errors/validation';

function host() {
  const res = { headersSent: false, status: jest.fn().mockReturnThis(), json: jest.fn() };
  const h = { switchToHttp: () => ({ getResponse: () => res }) } as unknown as ArgumentsHost;
  return { h, res };
}

describe('error format (TR-API-04)', () => {
  const filter = new AllExceptionsFilter();

  it('renders AppError with its code and status', () => {
    const { h, res } = host();
    filter.catch(new AppError('GROUP_FULL', 'This group already has 10 members.', { max: 10 }), h);
    expect(res.status).toHaveBeenCalledWith(409);
    expect(res.json).toHaveBeenCalledWith({
      error: {
        code: 'GROUP_FULL',
        message: 'This group already has 10 members.',
        details: { max: 10 },
      },
    });
  });

  it('maps Nest and throttler exceptions', () => {
    expect(filter.toBody(new NotFoundException('Cannot GET /x')).body.error.code).toBe('NOT_FOUND');
    expect(filter.toBody(new BadRequestException()).body.error.code).toBe('VALIDATION_FAILED');
    expect(filter.toBody(new ThrottlerException()).status).toBe(429);
    expect(filter.toBody(new HttpException('x', 503)).body.error).toMatchObject({
      code: 'UPSTREAM_UNAVAILABLE',
    });
    expect(filter.toBody(new HttpException({ foo: 1 }, 403)).body.error.message).toBe(
      'You cannot do this.',
    );
  });

  it('hides internal errors and keeps raw status codes', () => {
    const { h, res } = host();
    filter.catch(new Error('db password is hunter2'), h);
    expect(res.status).toHaveBeenCalledWith(500);
    expect(JSON.stringify(res.json.mock.calls[0][0])).not.toContain('hunter2');
    expect(filter.toBody({ status: 413 }).body.error.code).toBe('PAYLOAD_TOO_LARGE');
    expect(filter.toBody('weird').status).toBe(500);
  });

  it('does not write when headers were sent', () => {
    const { h, res } = host();
    res.headersSent = true;
    filter.catch(new AppError('NOT_FOUND', 'x'), h);
    expect(res.json).not.toHaveBeenCalled();
  });

  it('status table matches spec 13.3', () => {
    expect(ERROR_STATUS.UPGRADE_REQUIRED).toBe(426);
    expect(ERROR_STATUS.CONSENT_REQUIRED).toBe(403);
    expect(ERROR_STATUS.ID_CONFLICT).toBe(409);
    expect(ERROR_STATUS.REQUEST_EXPIRED).toBe(410);
    expect(statusForCode('RATE_LIMITED')).toBe(429);
    for (const [s, c] of [
      [401, 'UNAUTHENTICATED'],
      [410, 'REQUEST_EXPIRED'],
      [426, 'UPGRADE_REQUIRED'],
      [418, 'VALIDATION_FAILED'],
      [502, 'INTERNAL'],
    ] as const) {
      expect(codeForStatus(s)).toBe(c);
    }
    expect(defaultMessage('ID_CONFLICT')).toBe('ID_CONFLICT');
    expect(AppError.notFound('Post').message).toBe('Post not found.');
  });

  it('flattens nested validation errors', () => {
    expect(
      flattenValidationErrors([
        {
          property: 'changes',
          children: [
            {
              property: '0',
              children: [
                { property: 'id', constraints: { isString: 'id must be a string' }, children: [] },
              ],
            },
          ],
        },
      ]),
    ).toEqual([{ field: 'changes.0.id', constraints: ['id must be a string'] }]);
  });
});
