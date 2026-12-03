# 0008. Authentication with Clerk, plus a dev mode

- Status: Accepted; Google sign-in superseded by 0023
- Date: 30 Nov 2026
- Deciders: product owner, mobile lead, backend lead

## Context

Users sign in with Google or with an email one-time code. We did not want to run our own identity service during the hackathon. The Flutter SDK `clerk_flutter` is in beta (Appendix F). Local development and CI must work without Clerk keys or network access.

## Decision

- **Clerk** handles sign-in: Google, or email with a one-time code. The app uses `clerk_flutter` behind an `AuthGateway` interface. If the beta SDK fails, the fallback is Clerk's Frontend API with our own screens.
- The API checks Clerk JWTs (`CLERK_JWT_KEY`, `CLERK_AUTHORIZED_PARTIES`, 10 s clock skew), and the Clerk webhook is verified with `CLERK_WEBHOOK_SECRET`. Dev and prod instances have separate keys, and a token from the other instance is rejected (TR-NET-06).
- **Dev auth**: with `AUTH_MODE=dev` the API accepts `X-Dev-User: <username>` (TR-AUT-02). The API refuses to start in this mode when `NODE_ENV=production`. Local and CI default to `AUTH_MODE=dev`. AWS sets `AUTH_MODE=clerk` (infra/cdk).

## Consequences

- No password storage or OTP delivery to build.
- Until Clerk keys exist, all flows work in dev mode, and the Clerk code paths are unit-tested with mocks.
- Google sign-in needs an OAuth Android client for each application id and signing key (debug and release SHA-1).
