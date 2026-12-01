# Saku – mobile app (Flutter, Android)

Flutter 3.41.4 through fvm (`.fvmrc`). Run every command from this folder.

```
fvm flutter pub get
fvm dart run build_runner build --delete-conflicting-outputs
fvm flutter test
fvm flutter run --flavor dev --dart-define-from-file=env/local.json
cd android && ./gradlew :app:testDevDebugUnitTest
```

Flavors: `dev` (my.saku.app.dev), `staging` (my.saku.app.staging), `prod` (my.saku.app).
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
- Live API test: `SAKU_API_URL=http://localhost:3000 fvm flutter test test/integration`
  (optionally `SAKU_DEV_USER=meiling`; otherwise a throwaway user is created and deleted).
