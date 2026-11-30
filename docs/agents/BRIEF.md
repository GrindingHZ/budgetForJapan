# Build brief for coding agents (shared conventions)

Repository root: `/Users/gshbhd/henson/budgetForJapan` (monorepo, layout = spec 11.3).
The spec is `docs/spec/full-spec-v1.txt` (plain text; line numbers below). It is the source of truth.
Koban (the app we port from) is at `/Users/gshbhd/henson/koban` (Flutter app in `koban/koban/`, Supabase SQL in `koban/supabase/`). Read it, never modify it.

## Spec line map (docs/spec/full-spec-v1.txt)
- 0.1 Decisions: 51–111 · Part A business rules (sections 1–10): 111–549
- 11 Architecture 551–584 · 12 Mobile 585–823 (12.4 drift tables ~680, 12.6 sync ~720, 12.8 networking ~757)
- 13 Backend 824–1157 (13.4 endpoints ~887, 13.5 DB ~1009, 13.6 sync ~1078, 13.7 leaderboard ~1084)
- 14 AI 1158–1192 · 15 Infra/local stack/sim/seed 1193–1360 · 16 Phases 1361–1402
- 17 Test plan 1403–2198 · 18 Version control 2199–2259
- Appendix A constants 2260 · B prompts 2366 · C notification templates 2401 · D Koban port map 2480

## Fixed decisions (do not change)
- App name **BoLui**. Android application id `my.bolui.app` (+ `.dev`, `.staging` suffixes per flavor). Kotlin package / namespace `my.bolui.app`. Method channel prefix `my.bolui.app/` (e.g. `my.bolui.app/capture`, `my.bolui.app/listener`, `my.bolui.app/device`, `my.bolui.app/update`).
- UI look: `docs/design/ui-direction.md`. UI is presentation only; it never changes domain/data/API behaviour.
- Flutter: use **fvm Flutter 3.41.4 (Dart 3.11)**: `apps/mobile/.fvmrc` = `{"flutter":"3.41.4"}`; run `fvm flutter …` / `fvm dart …` from `apps/mobile`. Do not use the global `flutter` (3.27, too old). Pick package versions that resolve on Dart 3.11 (some newest releases need Dart 3.12; pub will pick older ones — e.g. flutter_riverpod 3.1.x, go_router 17.x).
- Backend: Node (local is v25; Docker images use `node:22-alpine`), NestJS 11, TypeORM 0.3, Postgres 16, npm (one package-lock per service, no workspaces).
- Money: exact decimals, strings with 2 places on the wire (`"12.50"`), `numeric(14,2)` in Postgres, TEXT in drift. Never floats.
- Time: MYT = Asia/Kuala_Lumpur (UTC+8, no DST). All month/day boundaries in MYT.
- Dart API client: **hand-written typed dio client** in `apps/mobile/lib/core/network/` and per-feature `data/datasources/remote/` (ADR 0004), checked against `packages/api-contract/openapi.json` by a contract test. The OpenAPI file is generated from NestJS and committed.
- Local ports: api 3000, sim-worker 7070, localstack 4566, postgres 5432, adminer 8080.
- Dev auth: `AUTH_MODE=dev` + header `X-Dev-User: <username>` (TR-AUT-02). Every request from the app sends `X-App-Version` and `X-App-Env`.
- AI: `AI_PROVIDER=fake` locally/CI. Models `claude-haiku-5-5` (guess) and `claude-opus-5-5` (insights). Use `@anthropic-ai/sdk` + zod per spec 14.
- No Firebase project exists yet: FCM must be optional (no `google-services.json` → push disabled, app still runs; server `FCM_SERVICE_ACCOUNT_JSON` empty → log-only fake sender).
- No Clerk keys exist yet: everything must work with `AUTH_MODE=dev`. Clerk code paths are written and unit-tested with mocks.

## Working rules
- Stay inside the directories your task owns. Other agents work in the same tree at the same time.
- **Do not run git commit / git add / git stash / git checkout.** The lead commits.
- No secrets in files. `.env` is git-ignored; `.env.example` holds safe defaults.
- Rule ids (BR-, TR-, TC-) in test names and in short comments where a rule is implemented.
- Keep `*.rules.ts` and `domain/rules` pure, with no TODOs (TR-PH-02).
- Finish with everything building and tests green, and report: what you built, exact commands you ran and their results, anything not done.
