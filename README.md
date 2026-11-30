# Saku

Saku is an Android money app for Malaysia. It **captures payments from bank and wallet notifications** (Maybank, Touch 'n Go, Grab, Google Wallet, plus a generic RM/MYR rule). You check each payment with a swipe. Saku **suggests categories** from your own history, a shared directory of businesses, and an AI guess that is only ever an option. It tracks a **50/30/20 plan** (Needs / Wants / Savings, by calendar month in Malaysia time), and adds friends, groups, posts, a monthly group **leaderboard** (lowest spending wins) and monthly **insights**.

The product and technical spec is in [`docs/spec/full-spec-v1.txt`](docs/spec/full-spec-v1.txt). Decisions are in [`docs/adr/`](docs/adr/README.md). How-tos are in [`docs/runbooks/`](docs/runbooks).

## Repository map

| Path                            | What                                                                                                           |
| ------------------------------- | -------------------------------------------------------------------------------------------------------------- |
| `apps/mobile`                   | Flutter app (Android): Riverpod, drift, clean architecture. Flavors dev, staging, prod. Flutter 3.41.4 via fvm |
| `apps/fake_bank`                | Debug-only Kotlin "Fake Bank" app (5 flavors) that posts bank notifications on the emulator                    |
| `services/api`                  | NestJS 11 + TypeORM + PostgreSQL 16 REST API (`/v1`), plus the job entry points                                |
| `services/sim-worker`           | Scenario runner and outbox that drives Fake Bank (port 7070)                                                   |
| `packages/api-contract`         | `openapi.json`, generated from the API and committed                                                           |
| `seed`                          | 10 deterministic personas (spec 15.4)                                                                          |
| `infra/cdk`                     | AWS CDK (TypeScript): network, data, api, jobs, releases                                                       |
| `docker-compose.yml`, `docker/` | Local stack                                                                                                    |
| `.github/`                      | CI (path-filtered, one `all-green` check), deploy, APK release, templates                                      |
| `docs/`                         | Spec, design direction, ADRs, runbooks                                                                         |

## Quick start

You need Docker, Node 22+, fvm, the Android SDK and JDK 17. Full instructions: [docs/runbooks/local-setup.md](docs/runbooks/local-setup.md).

```bash
make up                     # postgres (host :5433), localstack S3 (:4566), api (:3000), sim-worker (:7070)
make seed                   # 10 personas
emulator -avd Medium_Phone_API_36 &
make mobile-run             # dev flavor -> http://10.0.2.2:3000
make grant-listener         # notification access for the dev app
make fake-bank              # install the 5 Fake Bank apps
make sim SCENARIO=morning   # play payment notifications
```

Locally the API runs with `AUTH_MODE=dev` (send `X-Dev-User: <username>`) and `AI_PROVIDER=fake`. You need no Clerk, Anthropic or Firebase keys.

Run `make help` to list every target.

## Tests

| Level                                     | Command                                                         | Where it runs                         |
| ----------------------------------------- | --------------------------------------------------------------- | ------------------------------------- |
| API unit (80% service coverage)           | `make test-api`                                                 | CI `api`                              |
| API e2e on real Postgres (Testcontainers) | `make test-e2e`                                                 | CI `api`                              |
| OpenAPI drift check                       | `npm --prefix services/api run openapi:check`                   | CI `api`                              |
| sim-worker                                | `make test-sim`                                                 | CI `sim-worker`                       |
| Mobile unit / widget / contract           | `make test-mobile`                                              | CI `mobile`                           |
| Android (Kotlin) unit                     | `cd apps/mobile/android && ./gradlew :app:testDevDebugUnitTest` | CI `mobile`                           |
| Patrol on emulator                        | `patrol test --flavor dev …`                                    | CI `mobile` (PR label `run-emulator`) |
| Infra                                     | `make infra-synth`                                              | CI `infra`                            |

## Contributing and releases

See [CONTRIBUTING.md](CONTRIBUTING.md): Conventional Commits, PR rules, test levels, releases (`mobile-vX.Y.Z`, `api-vX.Y.Z`).
