# BoLui – mobile app (Flutter, Android)

Flutter 3.41.4 through fvm (`.fvmrc`). Run every command from this folder.

```
fvm flutter pub get
fvm dart run build_runner build --delete-conflicting-outputs
fvm flutter gen-l10n
fvm flutter analyze
fvm flutter test
cd android && ./gradlew :app:testDevDebugUnitTest
```

## Flavors and environment

Flavors: `dev` (my.bolui.app.dev, local API) and `prod` (my.bolui.app, the API on Render).

Each build reads one env file with `--dart-define-from-file` (only through
`lib/core/config/env.dart`):

| File | For |
| --- | --- |
| `env/local.json` | emulator against the local API (`10.0.2.2`) |
| `env/local-usb.json` | USB phone against the local API (`localhost` after `make adb-reverse`) |
| `env/prod.json` | the hosted API (`https://bolui-api.onrender.com`); CI injects the Clerk key |

Keys: `API_BASE_URL`, `CLERK_PUBLISHABLE_KEY`, `ENV_NAME` (`dev` or `prod`; dev builds show an
environment banner), `RELEASES_MANIFEST_URL` (self-updater `latest.json`; every file points at
the latest GitHub Release).

Push is optional: build with `--dart-define=FCM_ENABLED=true` and a `google-services.json` to turn
on FCM. Without it the app syncs on saves, start/resume, network back and every 15 min.

## Run against the local API

Start the local API from the repo root (`make up`, port 3000), then:

```
fvm flutter run --flavor dev --dart-define-from-file=env/local.json        # emulator
fvm flutter run --flavor dev --dart-define-from-file=env/local-usb.json    # USB phone
```

Grant notification access to the dev app with `tool/grant_listener.sh` (or `make grant-listener`).

## Signing in

Sign-in uses Clerk: Continue with Google, or email with a one-time code. The app works signed out;
online features (sync, social, insights) start after sign-in and the upload consent.

For local testing use a Clerk test email: any address of the form
`<anything>+clerk_test@example.com` accepts the code `424242` and no email is sent. A build with
an empty `CLERK_PUBLISHABLE_KEY` shows that sign-in is not set up.

## Builds

```
fvm flutter build apk --flavor dev --debug --dart-define-from-file=env/local.json
fvm flutter build apk --flavor prod --release --dart-define-from-file=env/prod.json
```

## Releases

Pushing a `mobile-vX.Y.Z` tag (matching the pubspec version) builds the signed prod APK and
publishes a GitHub Release with `bolui-X.Y.Z.apk` and then `latest.json`
(`{versionCode, versionName, apkUrl, sha256, notes}`). Installed apps read
`releases/latest/download/latest.json` once a day, download the APK, and install it only if its
SHA-256, package name and version code match.

## Device smoke test

Patrol on an emulator, after `tool/grant_listener.sh`:

```
patrol test -t integration_test/app_smoke_test.dart --flavor dev --dart-define-from-file=env/local.json
```

## API contract

Every path the app calls is checked against `packages/api-contract/openapi.json` by
`test/core/network/contract_test.dart`; add new endpoints to `ApiEndpoints.all`.

Post photos go straight to storage: the API answers `POST /v1/media/post-photo` with a
pre-signed `url` and `headers`, and the app PUTs the JPEG there with exactly those headers.

Deep links (`bolui://friend/<code>`, `bolui://post/<id>`, `bolui://group/<id>`) can be tried with
`adb shell am start -a android.intent.action.VIEW -d bolui://group/<id> my.bolui.app.dev`.
