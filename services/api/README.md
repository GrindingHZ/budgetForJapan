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

Without `S3_ENDPOINT` a host run keeps uploaded media in memory.

## Configuration

Locally nothing is required. Three optional secrets (put them in the repo root `.env` for compose,
or export them for a host run):

| Variable | Effect |
| --- | --- |
| `CLERK_SECRET_KEY` | Clerk auth. Without it the API starts but every authenticated route returns 401. Required in production (or `CLERK_JWT_KEY`). |
| `ANTHROPIC_API_KEY` | Uses Anthropic (`claude-haiku-5-5` for category guesses, `claude-opus-5-5` for insights). Empty: the built-in fake AI. |
| `FCM_SERVICE_ACCOUNT_JSON` | Firebase service account JSON for push. Empty: push is off (messages are only logged). |

Optional overrides (compose and the ECS task set some of them):

| Variable | Default |
| --- | --- |
| `DATABASE_URL` | `postgres://bolui:bolui@localhost:5433/bolui` (required in production) |
| `PORT` | `3000` |
| `LOG_LEVEL` | `debug`, `info` in production |
| `APP_ENV` | `dev` (must equal the app's `X-App-Env` header) |
| `MIN_APP_VERSION` | `1` (older `X-App-Version` gets 426) |
| `CROWD_HASH_SECRET` | a fixed dev value (required in production, at least 8 characters) |
| `S3_BUCKET` | `app-media-local` (required in production) |
| `AWS_REGION` | `ap-southeast-5` |
| `S3_ENDPOINT` | unset: AWS S3 in production, in-memory store elsewhere. Set for LocalStack (path-style addressing is then used). |
| `S3_PUBLIC_ENDPOINT` | `S3_ENDPOINT`; the host the phone uses in signed upload/view URLs |
| `CLERK_JWT_KEY` | unset; Clerk PEM public key for networkless token checks |
| `CLERK_AUTHORIZED_PARTIES` | unset; comma-separated `azp` values to accept |
| `CLERK_WEBHOOK_SECRET` | unset; svix secret for `POST /v1/webhooks/clerk` |

AWS credentials come from the SDK's default chain (compose passes LocalStack's `test`/`test`).
`NODE_ENV=production` is set by the Dockerfile `prod` target; with it the API refuses to start
when `DATABASE_URL`, a Clerk key, `CROWD_HASH_SECRET` or `S3_BUCKET` is missing.

## Scripts

| Script | What it does |
| --- | --- |
| `build` | `tsc` to `dist/` |
| `start:dev` | watch mode (tsc-watch) |
| `lint` | eslint + prettier check (`format` fixes) |
| `test` / `test:cov` | Jest unit tests; coverage gate 80% |
| `test:e2e` | Jest + Supertest against Postgres 16 in Testcontainers (Docker required) |
| `migration:run` / `migration:revert` | TypeORM CLI via ts-node |
| `migration:generate -- src/database/migrations/<Name>` | diff entities vs DB into a new migration (add it to `migrations/index.ts`) |
| `openapi` / `openapi:check` | write / drift-check `packages/api-contract/openapi.json` (no DB needed) |

Production image (`Dockerfile`, target `prod`): `node dist/main.js`; migrations
`node dist/database/migrate.js`; jobs `node dist/jobs/<name>.js` (`cleanup-daily`,
`account-deletion`, `insights-monthly`). Each job takes a Postgres advisory lock first, so a double
start does nothing.

AI contract run against the real API: `RUN_AI_CONTRACT=1 ANTHROPIC_API_KEY=sk-... npx jest anthropic.contract`.

## Tests and dev auth

The e2e suite signs in with an `X-Dev-User: <username>` header (the user is created on first use)
instead of Clerk tokens, and gets two extra routes: `POST /v1/dev/insights/{month}/generate` and
`POST /v1/dev/push-test`. This is switched on only in code, by the test helpers
(`startApp()` in `test/helpers/app.ts` passes `AppConfig.fromEnv(env, { devAuth: true })`). No
environment variable enables it, and `AppConfig` refuses it when `NODE_ENV=production`.

## Code rules

Controllers map HTTP ↔ DTOs; services hold business rules; repositories hold every TypeORM query
and inject `DataSource` (resolve repositories lazily so the app boots without a DB for OpenAPI);
other modules use a module's exported service, never its repository; pure calculations live in
`*.rules.ts` with unit tests and no Nest/TypeORM imports. Every endpoint needs
`@ApiOperation({operationId})` and typed DTO responses so the contract stays complete. Schema
changes only through migrations (`synchronize: false`).
