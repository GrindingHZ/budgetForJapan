# BoLui – mobile app (Flutter, Android)

Flutter 3.41.4 through fvm (`.fvmrc`). Run every command from this folder.

```
fvm flutter pub get
fvm dart run build_runner build --delete-conflicting-outputs
fvm flutter test
fvm flutter run --flavor dev --dart-define-from-file=env/local.json
cd android && ./gradlew :app:testDevDebugUnitTest
```

Flavors: `dev` (my.bolui.app.dev), `staging` (my.bolui.app.staging), `prod` (my.bolui.app).
Environment files: `env/local.json` (emulator), `env/local-usb.json` (USB phone with
`adb reverse`), `env/staging.json`, `env/prod.json`, read only through `lib/core/config/env.dart`.

## Accounts and sync (P3)

- Network: `lib/core/network/` (`apiDioProvider`, interceptors, `guardApi` → `ApiFailure(code)`,
  `ApiEndpoints`). Every path the app calls is checked against `packages/api-contract/openapi.json`
  by `test/core/network/contract_test.dart` — add new endpoints to `ApiEndpoints.all`.
- Sign-in: `AuthGateway` (`features/auth/domain`), Clerk via clerk_flutter, and in dev builds
  (`ENV_NAME=dev`) "Sign in as a seeded user" against an `AUTH_MODE=dev` API (ADR 0016).
  Online features check `onlineFeaturesEnabledProvider` (signed in + consent).
- Sync: `features/sync` (`SyncEngine`, `SyncScheduler`, `DriftSyncStore`), wired in
  `lib/core/di/session.dart`. Push is optional: `--dart-define=FCM_ENABLED=true` plus a
  `google-services.json` turn on FCM; without them the app syncs on saves, start/resume, network
  back and every 15 min (workmanager).
- Live API test: `BOLUI_API_URL=http://localhost:3000 fvm flutter test test/integration`
  (optionally `BOLUI_DEV_USER=meiling`; otherwise a throwaway user is created and deleted).

## Insights, push, deep links and updates (P7)

- Insights: Me → Insights (`/me/insights`, one month `/me/insights/YYYY-MM`), `features/insights`.
  The summary comes first with "Summary written by AI from the facts below." (or "Summary built from
  the facts below." for a template), then every live fact as its own row; "Written before later
  changes" when `changedSinceWritten` (BR-INS-05/06). Dev builds show **Generate now**
  (`POST /v1/dev/insights/{month}/generate`, lib/dev/, folded away in staging/prod).
- Settings → Notifications (`features/notifications`): one switch per push event
  (`GET/PATCH /v1/me/notification-settings`), optimistic with rollback.
- Push (only with `FCM_ENABLED=true`): pushes in front show a snack bar with Open; a tap (also the
  one that started the app) opens the route for `{type, id}` (`domain/rules/push_routing.dart`,
  `PushListener` in main.dart, `core/push/push_inbox.dart`).
- Deep links: `bolui://friend/<code>`, `bolui://post/<id>`, `bolui://group/<id>` (intent filter on
  MainActivity; go_router redirect in `core/router/deep_links.dart`). Try one:
  `adb shell am start -a android.intent.action.VIEW -d bolui://group/<id> my.bolui.app.dev`.
- Self-updater (`features/update`, TR-UPD-01): once a day it reads `RELEASES_MANIFEST_URL`
  (`latest.json`); Home shows "Update available" and Settings → Check for updates downloads the
  APK, checks its SHA-256 and hands it to `my.bolui.app/update`, which checks the package name and
  version code (ApkCheck) before the PackageInstaller session.
- Device tests: `integration_test/` with Patrol and `tool/grant_listener.sh`; see
  `docs/runbooks/e2e-emulator.md`.

## Social (P5/P6)

- Features `friends`, `groups`, `leaderboard`, `posts`, `feed`; providers in `lib/core/di/social.dart`,
  endpoints in `lib/core/network/social_endpoints.dart` (part of `ApiEndpoints.all`). Every social
  screen is gated on `onlineFeaturesEnabledProvider` (signed in + consent).
- Routes: `/friends/add?code=`, `/friends/qr`, `/friends/blocks`, `/friends` (→ Social, Friends tab),
  `/groups/:id` (with the leaderboard), `/posts/:id`, `/share/:paymentId`.
- Photos: picked with image_picker, shrunk with flutter_image_compress (JPEG, ≤ 1600 px, ≤ 5 MB),
  uploaded by a separate dio (no auth headers) to the pre-signed URL, then `POST /v1/posts`.
- BR-PST-05: paymentId → post ids live in shared_preferences (`posts.byPayment`), not drift, so no
  schema migration; the feed also refills it from my own posts' `paymentId`.
- Live check of E2E-07: `BOLUI_API_URL=http://localhost:3000 BOLUI_PHOTO=/path/to.jpg
  fvm flutter test test/integration/live_social_test.dart`.
