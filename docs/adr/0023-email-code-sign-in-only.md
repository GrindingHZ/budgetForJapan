# 0023. Email-code sign-in only

- Status: Accepted
- Date: 3 Dec 2026
- Deciders: product owner

## Context

BR-ACC-02 offered Google and email with a one-time code. Google ran through Clerk's OAuth page in an
in-app web view (ADR 0016). Google accounts that had never used BoLui could not sign up that way: Clerk
reset the sign-in after the callback and never created the sign-up. A native Google flow would need Google
Cloud OAuth clients per package and signing key and custom credentials in every Clerk instance. The owner
chose to drop Google instead.

## Decision

- Sign-in is email + one-time code only. The sign-in screen shows the email field and Send code, then the
  code field.
- Remove the Google path end to end: the button, `OAuthWebView`, `OAuthRequest`, the gateway and Clerk
  client OAuth calls, the direct `webview_flutter` dependency and the Google strings.
- `AuthGateway.configured` replaces the set of sign-in options.
- Clerk instances keep social connections off.

## Consequences

- No Google Cloud project, OAuth clients or SHA-1 registration are needed.
- Accounts first made with Google should still sign in with the email code for their Google address
  (Clerk keeps it as the account's email); check once on a device.
- `webview_flutter` stays in the build as a dependency of `clerk_flutter`.
