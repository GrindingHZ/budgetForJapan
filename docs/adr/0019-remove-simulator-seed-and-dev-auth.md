# 0019. Remove the simulator, seed data and dev sign-in

- Status: Accepted
- Date: 30 Nov 2026
- Deciders: product owner

## Context

Spec 15.3–15.4 asked for a notification simulator (Fake Bank app and sim-worker), ten seeded personas and a
dev sign-in mode for local testing. With real Clerk sign-in and the app verified on the emulator, the owner
wants only the app and the API in the repository, and only the configuration they truly need.

## Decision

- Delete `apps/fake_bank`, `services/sim-worker` and `seed`, with their CI, Makefile and docs.
- Remove `AUTH_MODE`: the API always uses Clerk. The `X-Dev-User` auth remains only as a seam inside the API
  e2e tests and cannot be turned on by configuration.
- Remove `AI_PROVIDER`: the API uses Anthropic when `ANTHROPIC_API_KEY` is set, otherwise a built-in fake.
- Local configuration is three optional secrets in `.env`: `CLERK_SECRET_KEY`, `ANTHROPIC_API_KEY`,
  `FCM_SERVICE_ACCOUNT_JSON`. Everything else has defaults in code or is set by Compose and the CDK stacks.

## Consequences

- Spec E2E scenarios that relied on seeded personas and Fake Bank are no longer automated; capture is
  covered by the app's rule and fixture tests, and by real devices.
- Local testing uses real Clerk test accounts (`<name>+clerk_test@example.com`, code `424242`).
