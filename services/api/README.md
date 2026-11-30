# Saku API (`services/api`)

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
`account-deletion`; `insights-monthly` comes in P7). Each job takes a Postgres advisory lock first,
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
                 (+ entity-only folders for friends, posts, insights; their services come later)
  jobs/          job runner (advisory lock), cleanup-daily, account-deletion
  openapi/       generate.ts
test/            e2e suites (*.e2e-spec.ts), Testcontainers global setup
```

Rules for adding code (TR-BE-01/02): controllers map HTTP ↔ DTOs; services hold business rules;
repositories hold every TypeORM query and inject `DataSource` (resolve repositories lazily so the app
boots without a DB for OpenAPI); other modules use a module's exported service, never its
repository; pure calculations live in `*.rules.ts` with unit tests and no Nest/TypeORM imports.
Every endpoint needs `@ApiOperation({operationId})` and typed DTO responses so the contract stays
complete. Schema changes only through migrations (`synchronize: false`).
