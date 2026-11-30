# sim-worker

Notification simulator backend for BoLui (spec 15.3, TR-SIM-02/04). It renders the Appendix C
templates, plays YAML scenarios and keeps one outbox per Fake Bank package. The Fake Bank app
(`apps/fake_bank`) long-polls the outbox and posts each item as a real Android notification. The
BoLui listener then captures it like a real bank notification.

Node + TypeScript (strict), Fastify 5, in-memory store (a restart drops the outbox). Port **7070**.

## Run

```bash
npm ci
npm run dev            # watch mode (tsx)
# or
npm run build && npm start
# or, from the repo root, via docker compose (service `sim-worker`, port 7070)
```

Environment variables (see `.env.example`):

| Var | Default | Meaning |
| --- | --- | --- |
| `PORT` | `7070` | HTTP port |
| `HOST` | `0.0.0.0` | Bind address |
| `SCENARIOS_DIR` | `./scenarios` | Scenario YAML directory (relative to the package) |
| `LEASE_MS` | `30000` | An item that is delivered but not acked is delivered again after this |
| `MAX_WAIT_S` | `60` | Upper limit for `?wait=` |
| `LOG_LEVEL` | `info` | pino level |

## Play a scenario

```bash
npm run sim -- morning                 # what `make sim SCENARIO=morning` runs
npm run sim -- duplicates --speed 2    # offsets divided by speed
npm run sim -- reload --url http://localhost:7070
npm run sim -- --list
```

The CLI reads `SIM_WORKER_URL` when `--url` is not given (default `http://localhost:7070`).

| Scenario | Persona / test | What it posts |
| --- | --- | --- |
| `morning` | spec 15.3 (verbatim) | Jaya Grocer, ZUS, reload, a Maybank + TnG RM 30.00 duplicate, gold promotion |
| `duplicates` | raj.k, E2E-06, TC-DUP-02, TC-CAP-10/11 | Maybank + TnG RM 30.00 3 s apart, one `repeat: 2`, one `groupSummary` |
| `cold-start` | kev.new, E2E-02/03 | TnG RM 6.90 to ZUS COFFEE, Maybank RM 8.00 to KEDAI RUNCIT AH SENG |
| `person-transfer` | siti.a, E2E-04 | Maybank transfer RM 300.00 to HAFIZ BIN RAHMAN |
| `reload` | aiman.k, E2E-05 | TnG reload RM 50.00 |
| `all-templates` | exploratory | One of each of the 18 Appendix C templates, 1 s apart |

Scenario format:

```yaml
name: morning
description: optional
persona: optional
steps:
  - { at: 0s, app: maybank, template: maybank_spent_at, vars: { amount: "12.50", merchant: "JAYA GROCER - PUBLIKA" } }
  - { at: 2s, app: tng, template: tng_paid_to, vars: { amount: "6.90", merchant: "ZUS COFFEE" }, repeat: 2, groupSummary: true }
```

`at` accepts `500ms`, `2s`, `1.5s`, `1m` (a bare number means seconds). Steps with the same offset
fire in file order. Money values must be quoted strings with 2 decimals (`"12.50"`). An unquoted
YAML `12.50` is a float and is rejected. Every step is rendered when the file loads, so a broken
scenario fails before anything is posted.

## API

App keys and packages (TR-SIM-01): `maybank` → `com.maybank2u.life`, `tng` →
`my.com.tngdigital.ewallet`, `grab` → `com.grabtaxi.passenger`, `gwallet` →
`com.google.android.apps.walletnfcrel`, `generic` → `dev.fakebank.generic`.

| Method | Path | Notes |
| --- | --- | --- |
| GET | `/health` | `{status:"ok"}` |
| GET | `/v1/templates` | `[{id, app, package, title, text, expected, vars, assumed}]` (Appendix C) |
| POST | `/v1/notifications` | `{app, template, vars, groupSummary?, repeat?}`. Renders and enqueues; returns 201 with the item. 400 for bad or missing vars and for a template of another app, 404 for an unknown template |
| GET | `/v1/scenarios` | `[{name, description, persona, steps, durationMs}]` |
| GET | `/v1/scenarios/:name` | The parsed scenario with its rendered steps |
| POST | `/v1/scenarios/:name/run` | `{speed?}` (body optional). Returns 202 `{runId, steps, durationMs, ...}` |
| GET | `/v1/runs`, `/v1/runs/:id` | Run status (`running` / `done` / `cancelled`, item ids) |
| DELETE | `/v1/runs/:id` | Cancel the remaining steps |
| GET | `/v1/outbox/:package?wait=25` | Long-poll. Returns `[{id, title, text, groupSummary?, repeat?}]` as soon as items exist, or `[]` after `wait` seconds |
| POST | `/v1/outbox/:id/ack` | Marks the item delivered for good (404 if unknown) |
| GET | `/v1/outbox[?package=]` | Debug view: every item with its state, number of deliveries and lease |
| DELETE | `/v1/outbox` | Clear all items |

A poll leases what it returns. If the item is not acked within `LEASE_MS`, the next poll
returns it again (a waiting poll is woken when the lease ends). Google Wallet items carry the
merchant as `title` and `RM{amount} with Visa ••{last4}` as `text`. `ref` defaults to `123456`
and `last4` to `1234`.

```bash
curl -s localhost:7070/v1/templates | jq '.[].id'
curl -s -XPOST localhost:7070/v1/notifications -H 'content-type: application/json' \
  -d '{"app":"maybank","template":"maybank_spent_at","vars":{"amount":"12.50","merchant":"JAYA GROCER - PUBLIKA"}}'
curl -s 'localhost:7070/v1/outbox/com.maybank2u.life?wait=25'
curl -s -XPOST localhost:7070/v1/outbox/<id>/ack
curl -s -XPOST localhost:7070/v1/scenarios/morning/run -H 'content-type: application/json' -d '{"speed":2}'
```

## Reaching it from Android (TR-NET-05)

* Emulator: `http://10.0.2.2:7070` (the Fake Bank default).
* USB phone: `adb reverse tcp:7070 tcp:7070`, then set `http://localhost:7070` in Fake Bank.

## Develop

```bash
npm run lint    # eslint + tsc --noEmit
npm test        # vitest: templates, scenarios and timing (fake timers), outbox long-poll/ack/redelivery, HTTP (fastify inject), CLI args
npm run build   # tsc -> dist/
```

The Kotlin copy of the templates in `apps/fake_bank/app/src/main/java/dev/fakebank/Templates.kt`
must stay in step with `src/templates.ts`. Both test suites check the same expected texts.
