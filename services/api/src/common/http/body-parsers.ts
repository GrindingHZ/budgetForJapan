import type { NextFunction, Request, RequestHandler, Response } from 'express';
import express from 'express';
import { codeForStatus, defaultMessage, errorBody } from '../errors/error-body';

export const DEFAULT_BODY_LIMIT = '1mb';
export const SYNC_PUSH_BODY_LIMIT = '5mb';
export const SYNC_PUSH_PATH = '/v1/sync/push';

/**
 * JSON body parsing with TR-SEC-02 limits: 1 MB everywhere, 5 MB for sync push. The raw body
 * is kept for svix webhook verification. Parse errors become the standard error envelope
 * (413 PAYLOAD_TOO_LARGE, 400 VALIDATION_FAILED).
 */
export function jsonBodyParser(): RequestHandler {
  const keepRaw = (req: Request & { rawBody?: Buffer }, _res: Response, buf: Buffer) => {
    req.rawBody = buf;
  };
  const small = express.json({ limit: DEFAULT_BODY_LIMIT, verify: keepRaw });
  const large = express.json({ limit: SYNC_PUSH_BODY_LIMIT });
  return (req: Request, res: Response, next: NextFunction) => {
    const parser = req.path === SYNC_PUSH_PATH ? large : small;
    parser(req, res, (err?: unknown) => {
      if (!err) return next();
      const status =
        typeof (err as { status?: unknown }).status === 'number'
          ? (err as { status: number }).status
          : 400;
      const code = codeForStatus(status);
      res
        .status(status)
        .json(
          errorBody(
            code,
            status === 413
              ? defaultMessage('PAYLOAD_TOO_LARGE')
              : 'The request body is not valid JSON.',
          ),
        );
    });
  };
}
