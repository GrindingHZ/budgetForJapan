# BoLui API (`services/api`)

NestJS 11 + TypeScript + TypeORM 0.3 + PostgreSQL 16. Spec: `docs/spec/full-spec-v1.txt`
section 13; conventions: `docs/agents/BRIEF.md`.

## Run

With docker compose, from the repo root (Postgres, LocalStack and the API in watch mode; migrations
run on start):

```sh
docker compose up -d
curl localhost:3000/health          # {"status":"ok","db":"ok"}
open http://localhost:3000/docs     # Swagger UI (not in production)
```

On the host, against the compose Postgres (published on port 5433), with no configuration:

```sh
cd services/api
npm ci
npm run migration:run
npm run start:dev
```

Without `S3_ENDPOINT` a host run keeps uploaded media in memory. Jobs run inside the API process
(see [Jobs](#jobs)), locally too.

## Deploy on Render

One web service with the Node runtime, defined by `render.yaml` at the repo root: root directory
`services/api`, build `npm ci --include=dev && npm run build`, start `npm run start:prod` (runs the
pending migrations, then the API), health check `/health`. Render sets `PORT`; the app trusts one
proxy hop, so the rate limit sees the client's IP.

**Supabase Postgres.** Use the **session pooler** connection string (Project → Connect → Session
pooler, port 5432, IPv4) and append `?sslmode=no-verify`:

```
postgresql://postgres.<project-ref>:<password>@aws-0-<region>.pooler.supabase.com:5432/postgres?sslmode=no-verify
```

node-postgres reads `sslmode` from the URL: TLS on, certificate chain not checked (Supabase's CA is
not in Node's store). Session mode is required: the jobs and migrations hold session advisory
locks, which the transaction pooler (port 6543) cannot keep. Every table has row level security
on with no policies, so Supabase's Data API (anon/authenticated keys) sees nothing; the API
connects as the table owner and is not affected. A migration that adds a table must enable RLS on
it (`test/smoke.e2e-spec.ts` checks).

**Supabase Storage.** Create a **private** bucket (the name goes in `S3_BUCKET`). Under Storage →
Settings → S3 Connection, enable the S3 protocol, copy the endpoint
(`https://<project-ref>.supabase.co/storage/v1/s3`) into `S3_ENDPOINT` and its region into
`AWS_REGION`, and create an access key pair for `AWS_ACCESS_KEY_ID` / `AWS_SECRET_ACCESS_KEY`.
These keys bypass storage policies: keep them on the server only. No bucket policy, lifecycle rule
or CORS is needed: the phone uploads with a pre-signed PUT and views with a pre-signed GET, and
`cleanup-daily` deletes photos that no post uses after 24 hours.

## Configuration

Locally nothing is required. Two optional secrets (put them in the repo root `.env` for compose,
or export them for a host run):

| Variable            | Effect                                                                                                                                                                                                                                                                                                  |
| ------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `CLERK_SECRET_KEY`  | Clerk auth. Without it the API starts but every authenticated route returns 401.                                                                                                                                                                                                                        |
| `ILMU_API_KEY`      | Makes ILMU the main AI provider (`ilmu-glm-5.3-flash` to read captured notifications, `ilmu-glm-5.3` for insights). See [ADR 0026](../../docs/adr/0026-ilmu-main-ai-provider.md).                                                                                                                       |
| `ANTHROPIC_API_KEY` | Uses Anthropic (`claude-haiku-5-5` to read captured notifications, `claude-opus-5-5` for insights): as the fallback when `ILMU_API_KEY` is set, alone otherwise. Both empty: `POST /v1/capture/extract` answers only from learned templates (503 when none matches) and insights use the built-in fake. |

In production (`NODE_ENV=production`) the API refuses to start unless these are set:

| Variable                                      | Value                                                                  |
| --------------------------------------------- | ---------------------------------------------------------------------- |
| `DATABASE_URL`                                | Supabase session pooler URI with `?sslmode=no-verify` (above)          |
| `CLERK_SECRET_KEY`                            | Clerk secret key (or set `CLERK_JWT_KEY` instead)                      |
| `CROWD_HASH_SECRET`                           | at least 8 characters; keep it stable (it keys the crowd voter hashes) |
| `S3_BUCKET`                                   | the private Supabase Storage bucket                                    |
| `S3_ENDPOINT`                                 | `https://<project-ref>.supabase.co/storage/v1/s3`                      |
| `AWS_ACCESS_KEY_ID` / `AWS_SECRET_ACCESS_KEY` | Supabase Storage S3 access key pair                                    |
| `AWS_REGION`                                  | the Supabase project region, e.g. `ap-southeast-1`                     |

Optional everywhere:

| Variable                            | Default                                                                                               |
| ----------------------------------- | ----------------------------------------------------------------------------------------------------- |
| `ILMU_API_KEY`, `ANTHROPIC_API_KEY` | unset (above)                                                                                         |
| `CLERK_WEBHOOK_SECRET`              | unset; svix secret for `POST /v1/webhooks/clerk`                                                      |
| `CLERK_AUTHORIZED_PARTIES`          | unset; comma-separated `azp` values to accept                                                         |
| `CLERK_JWT_KEY`                     | unset; Clerk PEM public key for networkless token checks                                              |
| `APP_ENV`                           | `prod` in production, else `dev` (must equal the app's `X-App-Env` header)                            |
| `MIN_APP_VERSION`                   | `1` (older `X-App-Version` gets 426)                                                                  |
| `AI_EXTRACT_USER_DAILY`             | `50`; notifications the AI reads per user per UTC day (ADR 0025)                                      |
| `AI_EXTRACT_GLOBAL_DAILY`           | `20000`; notifications the AI reads in total per UTC day                                              |
| `S3_PUBLIC_ENDPOINT`                | `S3_ENDPOINT`; the host signed into the phone's upload/view URLs (compose: the emulator's `10.0.2.2`) |
| `PORT`                              | `3000` (Render sets it)                                                                               |
| `LOG_LEVEL`                         | `info` in production, else `debug`                                                                    |

Outside production, `DATABASE_URL` defaults to `postgres://bolui:bolui@localhost:5433/bolui`,
`CROWD_HASH_SECRET` to a fixed dev value, `S3_BUCKET` to `app-media-local`, `AWS_REGION` to
`ap-southeast-1`, and without `S3_ENDPOINT` media is kept in memory. Whenever `S3_ENDPOINT` is set
the S3 client uses path-style addressing (Supabase and LocalStack need it).

## Photo uploads

`POST /v1/media/post-photo {contentType, sizeBytes}` checks the type (JPEG/PNG) and the declared
size (≤ 5 MB) and returns `{key, url, method: "PUT", headers: {"Content-Type"}, expiresAt}`: a
pre-signed PUT valid 15 minutes whose signature covers `Content-Type`. A PUT cannot limit the
size, so `POST /v1/posts` checks the stored object with HeadObject (exists, under the caller's
prefix, ≤ 5 MB, JPEG/PNG) before using `photoKey`.

## Notifications

There is no push (ADR 0021). Other modules call `NotificationsService.notify(event, userIds,
payload)`, which stores one `user_notifications` row per recipient with the spec 7.5 text, skipping
users who turned the event off and throttling reactions to one per post per 10 minutes. The app
reads `GET /v1/me/notifications?after=<cursor>` after each sync and shows new items as local
notifications.

## Jobs

The API process schedules the jobs (`@nestjs/schedule`, `Asia/Kuala_Lumpur`) in every environment
except tests:

| Job                                                                                                                   | When             | By hand                        |
| --------------------------------------------------------------------------------------------------------------------- | ---------------- | ------------------------------ |
| `insights-monthly`                                                                                                    | 00:30 on the 1st | `npm run job:insights`         |
| `cleanup-daily` (expired requests, tombstones, AI cache, reaction throttles, inbox items over 30 days, orphan photos) | 03:00 daily      | `npm run job:cleanup`          |
| `account-deletion`                                                                                                    | every 15 minutes | `npm run job:account-deletion` |

Each run takes a Postgres advisory lock first, so several instances (or a run by hand) never run
a job twice at once. The by-hand scripts run `node dist/jobs/<name>.js` after `npm run build`, with
the same environment as the API (Render Shell: `cd services/api && npm run job:cleanup`).

## Scripts

| Script                                                  | What it does                                                                                                        |
| ------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------- |
| `build`                                                 | `tsc` to `dist/`                                                                                                    |
| `start:prod`                                            | migrations, then the API (Render's start command)                                                                   |
| `start:dev`                                             | watch mode (tsc-watch)                                                                                              |
| `lint`                                                  | eslint + prettier check (`format` fixes)                                                                            |
| `test` / `test:cov`                                     | Jest unit tests; coverage gate 80%                                                                                  |
| `test:e2e`                                              | Jest + Supertest against Postgres 16 (and LocalStack for `storage.e2e-spec.ts`) in Testcontainers (Docker required) |
| `migration:run` / `migration:revert`                    | TypeORM CLI via ts-node                                                                                             |
| `migration:generate -- src/database/migrations/<Name>`  | diff entities vs DB into a new migration (add it to `migrations/index.ts`)                                          |
| `job:insights` / `job:cleanup` / `job:account-deletion` | run one job now (built `dist/`)                                                                                     |
| `openapi` / `openapi:check`                             | write / drift-check `packages/api-contract/openapi.json` (no DB needed)                                             |

AI contract run against the real API: `RUN_AI_CONTRACT=1 ANTHROPIC_API_KEY=sk-... npx jest anthropic.contract`.

## Tests and dev auth

The e2e suite signs in with an `X-Dev-User: <username>` header (the user is created on first use)
instead of Clerk tokens, and gets one extra route: `POST /v1/dev/insights/{month}/generate`.
This is switched on only in code, by the test helpers
(`startApp()` in `test/helpers/app.ts` passes `AppConfig.fromEnv(env, { devAuth: true })`). No
environment variable enables it, and `AppConfig` refuses it when `NODE_ENV=production`.

## Code rules

Controllers map HTTP ↔ DTOs; services hold business rules; repositories hold every TypeORM query
and inject `DataSource` (resolve repositories lazily so the app boots without a DB for OpenAPI);
other modules use a module's exported service, never its repository; pure calculations live in
`*.rules.ts` with unit tests and no Nest/TypeORM imports. Every endpoint needs
`@ApiOperation({operationId})` and typed DTO responses so the contract stays complete. Schema
changes only through migrations (`synchronize: false`).
