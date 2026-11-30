# 0005. App name: Saku

- Status: Superseded by 0018
- Date: 30 Nov 2026
- Deciders: product owner, mobile lead, backend lead

## Context

The spec uses the placeholder "[App name]". Package ids, Kotlin namespaces, method channels, Docker and AWS resource names all need a fixed name early, because changing an Android application id after testers install the app means a new app.

## Decision

The app is called **Saku**.

- Android application id `my.saku.app`, with `.dev` and `.staging` suffixes for the dev and staging flavors (TR-NET-02). Kotlin namespace `my.saku.app`.
- Method channel prefix `my.saku.app/` (`/capture`, `/listener`, `/device`, `/update`).
- Notification listener: `my.saku.app.listener.ExpenseNotificationListener`.
- Docker Compose project `saku`; AWS resources prefixed `saku-<env>`; SSM parameters under `/saku/<env>/`.
- Local Postgres database, user and password are all `saku`.

## Consequences

- All three flavors can be installed on one phone side by side.
- Wherever the spec says "[App name]", read Saku.
