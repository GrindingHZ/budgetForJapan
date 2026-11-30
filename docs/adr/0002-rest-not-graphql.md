# 0002. API style: REST with OpenAPI, not GraphQL

- Status: Accepted
- Date: 30 Nov 2026
- Deciders: product owner, mobile lead, backend lead

## Context

The mobile app talks to a NestJS backend. GraphQL was considered for flexible queries. The API's shape is fixed and small: two batch sync endpoints (push, pull), S3 pre-signed upload URLs, Clerk webhooks (plain HTTP), and fixed-shape feed and leaderboard responses (spec 11.2, TR-API-00).

## Decision

The API is **REST over HTTPS with JSON**, versioned under `/v1`, and documented with OpenAPI generated from `@nestjs/swagger` decorators. The generated `packages/api-contract/openapi.json` is committed, and CI fails if the committed file differs from a fresh generation (`npm run openapi:check` in `api.yml`).

## Consequences

- It fits the NestJS module/controller/service pattern, and HTTP caching and idempotency (client-generated ids) stay simple.
- We don't need GraphQL's schema, resolvers, N+1 batching or caching workarounds.
- New views need new endpoints. That is acceptable for a fixed set of screens.
- The Dart client is hand-written and checked against `openapi.json` (ADR 0004), which replaces the generated client mentioned in TR-API-00.
