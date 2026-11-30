# BoLui API (`services/api`)

NestJS 11 + TypeScript (strict) + TypeORM 0.3 + PostgreSQL 16. Spec: `docs/spec/full-spec-v1.txt`
section 13; conventions: `docs/agents/BRIEF.md`.

## Run

With the local stack (from the repo root):

```sh
make up                     # postgres, localstack, api (dev target: migrations + watch), sim-worker
curl localhost:3000/health  # {"status":"ok","db":"ok"}
open http://localhost:3000/docs   # Swagger UI (not in production)
```

On the host (Postgres from compose on port 5433):

```sh
cd services/api
cp .env.example .env
npm ci
npm run migration:run
npm run start:dev
curl -H 'X-Dev-User: meiling' localhost:3000/v1/me
```

`AUTH_MODE=dev` + `X-Dev-User: <username>` resolves that user and creates it if missing (TR-AUT-02).
Dev-only routes (`/v1/dev/*`) are registered only when `AUTH_MODE=dev` and `NODE_ENV` is not
production; the API refuses to start with `AUTH_MODE=dev` and `NODE_ENV=production`.

## Scripts

| Script | What it does |
| --- | --- |
| `build` | `tsc` to `dist/` |
| `start:dev` | watch mode (tsc-watch) |
| `lint` | eslint + prettier check (`format` fixes) |
| `test` / `test:cov` | Jest unit tests (services with mocked repositories, every `*.rules.ts`); coverage gate 80% |
| `test:e2e` | Jest + Supertest against Postgres 16 in Testcontainers (Docker required) |
| `migration:run` / `migration:revert` | TypeORM CLI via ts-node (`src/database/data-source.ts`) |
| `migration:generate -- src/database/migrations/<Name>` | diff entities vs DB into a new migration (add it to `migrations/index.ts`) |
| `openapi` (`openapi:generate`) / `openapi:check` | write / drift-check `packages/api-contract/openapi.json` (no DB needed) |

Production image (`Dockerfile`, target `prod`): `node dist/main.js`; migrations
`node dist/database/migrate.js`; jobs `node dist/jobs/<name>.js` (`cleanup-daily`,
`account-deletion`, `insights-monthly` for the previous MYT month). Each job takes a Postgres advisory lock first,
so a double start does nothing (TR-JOB-01).

## Layout

```
src/
  main.ts  bootstrap.ts  app.module.ts
  config/        zod env schema (13.11) + typed AppConfig
  common/        errors (envelope + codes), auth decorators (@Public, @CurrentUser,
                 @RequiresConsent, @RequiresProfile), guards (app version/env, Clerk + dev auth,
                 profile requirements, per-user throttler), logging (pino redaction), body limits,
                 pagination, money.rules.ts, time.rules.ts (MYT), Clock
  database/      DataSource options, snake naming, base entities, migrations/, migrate.ts
  modules/       health auth users devices categories payments sync suggestions groups media dev
                 ai (CategoryGuesser / InsightWriter: Anthropic + Fake) insights (facts, validator, job)
                 notifications (7.5 texts, PushSender: FCM or log-only) friends groups posts
                 (feed, reactions) media (pre-signed POST/GET) leaderboard (13.7)
  jobs/          job runner (advisory lock), cleanup-daily, account-deletion, insights-monthly
  openapi/       generate.ts
test/            e2e suites (*.e2e-spec.ts), Testcontainers global setup
```

## AI (spec 14)

`AI_PROVIDER=fake` (default, local and CI) uses deterministic fakes; `AI_PROVIDER=anthropic` needs
`ANTHROPIC_API_KEY` and uses `AI_GUESS_MODEL` (claude-haiku-5-5) and `AI_INSIGHT_MODEL`
(claude-opus-5-5). Only `src/modules/ai/anthropic-*.ts` import `@anthropic-ai/sdk`; SDK details are
in `docs/adr/0015-ai-sdk-notes.md`. Every AI failure means "no answer" (no chip, or the template
insight), never a failed request. Manual contract run against the real API:

```sh
RUN_AI_CONTRACT=1 ANTHROPIC_API_KEY=sk-... npx jest anthropic.contract
```

Dev: `POST /v1/dev/insights/2026-11/generate` (with `X-Dev-User`) builds the caller's insight now.

## Social, media and push (spec 7, 8, 13.8–13.9)

- Push: `FCM_SERVICE_ACCOUNT_JSON` empty → `LogPushSender` (logs and records messages; e2e tests
  assert on it). Other modules call `NotificationsService.notify(event, userIds, payload)`; it
  applies the per-user toggles, the reaction throttle (table `push_throttles`) and removes tokens
  FCM rejects. `POST /v1/dev/push-test` sends a test push to the caller.
- Media: without `S3_BUCKET` an in-memory store is used (tests). With LocalStack, server calls go
  to `S3_ENDPOINT` and upload/view URLs are signed for `S3_PUBLIC_ENDPOINT` (TR-NET-04).
- Exported for other modules: `FriendsService.areFriends / isBlockedEitherWay / friendIds`,
  `GroupsService.isMember / memberGroupIds / memberIds / groupsOf`,
  `LeaderboardService.ranksForUser(userId, month)` (insights F10), `MediaService`, `PostsService`.

Rules for adding code (TR-BE-01/02): controllers map HTTP ↔ DTOs; services hold business rules;
repositories hold every TypeORM query and inject `DataSource` (resolve repositories lazily so the app
boots without a DB for OpenAPI); other modules use a module's exported service, never its
repository; pure calculations live in `*.rules.ts` with unit tests and no Nest/TypeORM imports.
Every endpoint needs `@ApiOperation({operationId})` and typed DTO responses so the contract stays
complete. Schema changes only through migrations (`synchronize: false`).
