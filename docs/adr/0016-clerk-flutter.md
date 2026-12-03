# 0016. clerk_flutter 0.0.18-beta behind AuthGateway; dev sign-in only in dev builds

- Status: Accepted; Google sign-in superseded by 0023
- Date: 30 Nov 2026
- Deciders: mobile lead

## Context

Spec 12.1 / TR-AUT-01 picks `clerk_flutter` (beta) for Google and email-code sign-in and asks for an
`AuthGateway` interface so it can be swapped (Appendix F: the fallback is Clerk's Frontend API with our
own screens). TR-AUT-02 asks for "Sign in as a seeded user" in the dev flavor only, and says the staging
and prod flavors must not contain that code ("separate source set per flavor"). Android flavor source sets
do not apply to Dart code. No Clerk keys exist yet (BRIEF): everything must work with `AUTH_MODE=dev`.

We checked the newest `clerk_flutter` on our pinned toolchain (Flutter 3.41.4 / Dart 3.11, ADR 0006).

## Decision

- **Use `clerk_flutter` 0.0.18-beta** (with `clerk_auth` 0.0.18-beta pinned to the same version). It needs
  Dart ≥ 3.6.2 and Flutter ≥ 3.27.4, resolves with our other pins, and the dev APK builds with it
  (it brings `webview_flutter`, `url_launcher`, `passkeys`, `image_picker`). The Frontend-API fallback
  was not needed.
- Wrap it: `features/auth/domain/repositories/auth_gateway.dart` (pure Dart) is the only interface the app
  uses. `ClerkAuthGateway` (`features/auth/data/gateways/`) talks to Clerk through a thin `ClerkClient`
  adapter (`SdkClerkClient` = `ClerkAuthState` from clerk_flutter), so the gateway is unit-tested with a
  fake client and no keys.
  - Email + one-time code: `attemptSignIn(strategy: email_code, identifier)`, then the code. A new email
    (`form_identifier_not_found`) goes through `attemptSignUp(strategy: email_code)` with the same code.
  - Google: `oauthSignIn(oauth_google)`; the app shows the returned URL in its own in-app WebView
    (`OAuthWebView`, Clerk's user agent, stop at `com.clerk.flutter://callback`) and completes with
    `parseDeepLink`. This is the same flow as clerk_flutter's own SSO overlay, without its widgets.
  - Tokens: `sessionToken()` before every request (the SDK caches the ~60 s token); after a 401 the
    interceptor asks again with `forceRefresh` (refresh the client, then a new token).
  - With an empty `CLERK_PUBLISHABLE_KEY` the gateway offers no options and the sign-in screen says
    "Google and email sign-in are not set up in this build."
- **Dev sign-in is a compile-time branch.** `Env.isDevBuild` is `const bool = ENV_NAME == 'dev'`. The dev
  gateway lives in `lib/dev/` and is reached only through `devAuthGatewayFactory`, called inside
  `if (Env.isDevBuild)` in `core/di/session.dart`. With `ENV_NAME=staging|prod` the branch is constant-false,
  so the AOT compiler drops it and tree-shakes `lib/dev/` out of the build. The prod build is checked: its
  `libapp.so` contains no `bolui.devAuth.username` (the dev gateway's settings key). A prod build cannot
  select dev sign-in at run time either: `devGatewayProvider` is null and `SessionAuthGateway` rejects
  `signInAsDevUser` and never restores a stored dev session. Servers ignore `X-Dev-User` unless
  `AUTH_MODE=dev` outside production.

## Consequences

- Swapping Clerk (or moving to the Frontend API) touches `SdkClerkClient` only.
- clerk_flutter is beta: upgrades are pinned to an exact `clerk_auth` version and need a re-test of both
  sign-in methods on a device once keys exist. Google in a WebView may be refused by Google for some
  OAuth clients; the fallback is `launchUrl` in the browser with an app deep link, behind the same gateway.
- Clerk sign-in is not exercised end-to-end until a Clerk dev instance exists; dev sign-in covers the
  local stack, the emulator and CI.
