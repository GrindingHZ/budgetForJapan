# 0018. App name: BoLui

- Status: Accepted (supersedes 0005)
- Date: 30 Nov 2026
- Deciders: product owner

## Context

ADR 0005 named the app Saku. Before any release the owner renamed it to **BoLui**, Malaysian Hokkien slang
*bô lui* ("no money"). An Android application id can never change once testers or the Play Store have the
app, so the rename had to happen now or never.

## Decision

Rename everything, not only the label:

| Thing | Before | After |
|---|---|---|
| App name (prod / staging / dev) | Saku / Saku Staging / Saku Dev | BoLui / BoLui Staging / BoLui Dev |
| Application id | `my.saku.app` (+ `.staging`, `.dev`) | `my.bolui.app` (+ `.staging`, `.dev`) |
| Kotlin package, method channels | `my.saku.app`, `my.saku.app/…` | `my.bolui.app`, `my.bolui.app/…` |
| Dart package | `saku` | `bolui` |
| Deep links and friend QR | `saku://…` | `bolui://…` |
| Local stack (compose project, Postgres db/user, volumes) | `saku` | `bolui` |
| AWS (CDK stacks, secrets, SSM, log groups) | `saku-<env>-…` | `bolui-<env>-…` |

The pocket icon and colours stay (an empty pocket).

## Consequences

- Phones with the old `my.saku.app.dev` keep it as a separate app; uninstall it.
- Local data under the old names stays in the Docker volumes `saku_pgdata`, `saku_localstack-data`,
  `saku_api-node-modules`; run `make up && make seed` for the new `bolui` stack, then remove the old volumes.
- Nothing was deployed to AWS or shipped to testers, so no user data moves.
