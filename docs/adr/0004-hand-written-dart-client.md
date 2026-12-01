# 0004. Hand-written typed dio client, checked against openapi.json

- Status: Accepted (changes TR-API-00 / 11.3)
- Date: 30 Nov 2026
- Deciders: product owner, mobile lead, backend lead

## Context

Spec TR-API-00 and 11.3 say the Dart client and models are generated from `openapi.json` with openapi-generator (`dart-dio`) into `packages/api-contract`.

When we tried this for BoLui, the generated `dart-dio` output did not fit the rest of the app:

- It uses `built_value` / `built_collection` and its own build_runner step. That conflicts with the drift and freezed build_runner setup in `apps/mobile` (builder ordering, duplicate `part` files, and slow, fragile builds).
- Its package constraints (built_value, analyzer, dio versions) do not resolve together with our pins on Dart 3.11 / Flutter 3.41.4 (ADR 0006).
- It produces a separate model hierarchy we would have to map to our freezed domain models anyway.

## Decision

- We **hand-write** a small typed `dio` client: shared setup in `apps/mobile/lib/core/network/` (base URL from env, `X-App-Version`, `X-App-Env`, auth header, timeouts and retries per TR-NET-09), plus one remote data source per feature in `features/<feature>/data/datasources/remote/`, with freezed DTOs.
- `packages/api-contract/openapi.json` stays the single source of truth. It is generated from NestJS, committed, and drift-checked in CI.
- A **contract test** in `apps/mobile` loads `openapi.json` and checks that every endpoint the client calls exists with the same method and path, and that DTO fields match the schema (names, required fields, types; money is a string with 2 decimals).
- TR-PH-01 still applies: a phase that adds endpoints commits the `openapi.json` change first, and mobile writes or updates the matching data source and contract test.

## Consequences

- There is one build_runner pipeline (drift + freezed + riverpod) in the app.
- A little more code to write by hand. In return the DTOs are readable and match our domain types.
- Drift between the client and the API is caught by the contract test (mobile CI) and the OpenAPI drift check (api CI), not by regeneration.
- `packages/api-contract` holds `openapi.json` only, not a generated Dart package.
