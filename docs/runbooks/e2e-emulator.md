# E2E on the emulator (Patrol, Fake Bank, sim-worker)

How to run the device tests (spec 17.1 "Integration (device)") and the end-to-end scenarios
E2E-01 to E2E-13 (spec 17.3) on the Android emulator against the local stack. Read
[local-setup.md](local-setup.md) first: it installs the tools and explains the stack.

## 1. One-time setup

```bash
# Patrol CLI: patrol 4.12.x (apps/mobile/pubspec.yaml) pairs with patrol_cli 4.10.x.
fvm dart pub global activate patrol_cli 4.10.0
# patrol runs `dart` and `flutter` from PATH: put the fvm SDK (3.41.4) first, not the global one.
export PATH="$HOME/fvm/versions/3.41.4/bin:$PATH:$HOME/.pub-cache/bin"
patrol doctor
```

Always pass `--device <serial>` (from `adb devices`): on a Mac with several targets patrol asks
which one to use, and without a terminal (CI, scripts) that prompt loops forever.
Without the fvm SDK first on `PATH`, `patrol` fails with "patrol_cli as globally activated doesn't
support Dart 3.6.0".

The native setup is already in the repo:

- `apps/mobile/android/app/build.gradle.kts`: `testInstrumentationRunner = "pl.leancode.patrol.PatrolJUnitRunner"`,
  `clearPackageData = true`, `execution = "ANDROIDX_TEST_ORCHESTRATOR"` and the orchestrator `androidTestUtil`.
- `apps/mobile/android/app/src/androidTest/java/my/bolui/app/MainActivityTest.java` runs every Dart test of
  `apps/mobile/integration_test/`.
- `apps/mobile/pubspec.yaml` has the `patrol:` section (app name, `my.bolui.app.dev`, flavor `dev`).

## 2. Every run

```bash
# Stack and seed: each E2E scenario starts from a fresh seed (spec 17.3).
make up
make seed

# Emulator (do not start a second one if Medium_Phone_API_36 already runs).
adb devices || emulator -avd Medium_Phone_API_36 &

# Fake Bank: the 5 flavors with the real bank package names (TR-SIM-01).
make fake-bank            # then open each "… (Fake)" app once and allow its notifications

# The dev app, then notification access without the Settings screen.
cd apps/mobile
fvm flutter build apk --flavor dev --debug --dart-define-from-file=env/local.json
adb install -r build/app/outputs/flutter-apk/app-dev-debug.apk
tool/grant_listener.sh    # adb shell cmd notification allow_listener my.bolui.app.dev/my.bolui.app.listener.ExpenseNotificationListener
```

`tool/grant_listener.sh` also grants `POST_NOTIFICATIONS` and fails when access did not stick. Use
`ADB_SERIAL=emulator-5556` for a second emulator (E2E-12) and `APP_ID=…` for another flavor.
`make grant-listener` runs the same `adb` command.

## 3. The Patrol smoke test

```bash
cd apps/mobile
patrol test --device emulator-5554 -t integration_test/app_smoke_test.dart \
  --flavor dev --dart-define-from-file=env/local.json
# another persona:
patrol test --device emulator-5554 -t integration_test/app_smoke_test.dart --flavor dev \
  --dart-define-from-file=env/local.json --dart-define=BOLUI_E2E_USER=kev.new
```

It starts the dev app (first-run screens skipped through settings), checks Home and the tracking pill,
signs in as a seeded user through "Sign in as a seeded user" (TR-AUT-02), agrees to the upload notice when
asked, and checks Home again ("Tracking payments", latest payments restored through sync pull). Patrol
reinstalls the app's data before each test (`clearPackageData`); run `tool/grant_listener.sh` again if
the tracking pill shows "Tracking stopped".

Patrol tests run only through `patrol test` (patrol_cli builds the test APK with the instrumentation
runner and talks to the app); `fvm flutter test` skips `integration_test/` (unit and widget tests only).

## 4. Playing notifications

`make sim SCENARIO=<name>` plays `services/sim-worker/scenarios/<name>.yaml`; Fake Bank polls the
sim-worker outbox and posts each notification (TR-SIM-02). One notification without a scenario:

```bash
curl -s -X POST localhost:7070/v1/notifications -H 'content-type: application/json' \
  -d '{"app":"maybank","template":"maybank_spent_at","vars":{"amount":"12.50","merchant":"JAYA GROCER - PUBLIKA"}}'
npm --prefix services/sim-worker run sim -- --list     # scenarios
curl -s localhost:7070/v1/templates                     # templates (Appendix C)
```

## 5. E2E-01 to E2E-13

Each row starts from `make seed` and a fresh app install (or Account → Sign out, then remove the
phone's data). "Sign in" means Me → Account → Sign in → Sign in as a seeded user → the persona.

| ID     | Persona                    | Steps                                                                                                                                             | Expected                                                                                                |
| ------ | -------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------- |
| E2E-01 | meiling                    | Sign in (restore). `make sim SCENARIO=morning` (first step: Maybank "SPENT RM 12.50 AT JAYA GROCER - PUBLIKA"). Check payments, swipe right.       | Groceries picked from memory; Plan updates; Settings → Sync status shows no pending change.            |
| E2E-02 | kev.new                    | Sign in. `make sim SCENARIO=cold-start` (TnG "paid RM 6.90 to ZUS COFFEE").                                                                       | Food picked with "Most people pick".                                                                    |
| E2E-03 | kev.new                    | Second card of `cold-start` (Maybank "paid RM 8.00 to KEDAI RUNCIT AH SENG"): tap the Suggested chip, save. Post the same notification 3 more times with `curl` (template `maybank_m2u_paid`). | "Suggested" chip on the first; after 3 saves memory picks it on the 4th.                               |
| E2E-04 | siti.a                     | Sign in. `make sim SCENARIO=person-transfer`.                                                                                                     | No lookup request (API log); memory chips shown.                                                       |
| E2E-05 | aiman.k                    | Sign in. `make sim SCENARIO=reload`.                                                                                                              | Own transfer; Plan totals unchanged.                                                                   |
| E2E-06 | raj.k                      | Sign in. `make sim SCENARIO=duplicates`.                                                                                                          | One card for the RM 30.00 pair; the repeat and the group summary make no extra card.                   |
| E2E-07 | danieltan → meiling        | Daniel: open a payment → Share with a photo to Housemates PJ and Friends. Meiling (second emulator or after switching user): Social → Feed, react. | Post shown once in Meiling's feed; Daniel gets a push (with FCM) or the API log shows the fake send.   |
| E2E-08 | farah.saves                | Social → Groups → Office Lunch → leaderboard → November. Hide Farah's largest payment, then Wei Jie's (as weijie).                                | Farah first, Wei Jie last; hiding Farah's does not move her; hiding Wei Jie's changes his total.       |
| E2E-09 | kev.new                    | Join a 6th group by code; request to join YTL Hack Crew; the owners approve.                                                                     | Approval fails with GROUP_LIMIT_REACHED / GROUP_FULL messages.                                         |
| E2E-10 | danieltan                  | Me → Insights → **Generate now** (dev builds; `POST /v1/dev/insights/{month}/generate` for last month, or `curl -X POST -H 'X-Dev-User: danieltan' -H 'X-App-Env: dev' localhost:3000/v1/dev/insights/2026-10/generate`). Open October. | Summary labelled "Summary written by AI from the facts below." (fake AI passes validation); F05 and F06 rows shown. |
| E2E-11 | weijie                     | Me → Account → Delete account. Others reopen their groups and feeds.                                                                              | Wei Jie gone from members, leaderboards and feeds.                                                     |
| E2E-12 | nurul.h (2 emulators)      | Sign in on both; airplane mode on both; edit the same payment on each (second edit later); airplane mode off.                                     | The later edit wins on both after sync.                                                                |
| E2E-13 | hafiz.r                    | Sign in; airplane mode; `make sim SCENARIO=all-templates` (or 5 `curl` posts); save 5 cards; airplane mode off.                                   | All 5 synced (Sync status: 0 waiting); no duplicates on the server.                                    |

Insights deep links and pushes: a push `insight_ready` with `id: 2026-10` opens Me → Insights → October
2026; `adb shell am start -a android.intent.action.VIEW -d bolui://post/<id> my.bolui.app.dev` opens a post,
`bolui://group/<id>` a group and `bolui://friend/<code>` Add friend (spec 12.1).

## 6. Self-updater on the emulator (TC-UPD-01, manual)

`env/local.json` points `RELEASES_MANIFEST_URL` at LocalStack
(`http://10.0.2.2:4566/bolui-releases/android/latest.json`). Build a dev APK with a higher
`version: X.Y.Z+N`, upload it and a `latest.json` with its SHA-256:

```bash
cd apps/mobile
fvm flutter build apk --flavor dev --debug --dart-define-from-file=env/local.json --build-number 999
sha=$(shasum -a 256 build/app/outputs/flutter-apk/app-dev-debug.apk | cut -d' ' -f1)
docker compose exec -T localstack awslocal s3 cp - s3://bolui-releases/android/999/app.apk < build/app/outputs/flutter-apk/app-dev-debug.apk
printf '{"versionCode":999,"versionName":"9.9.9","apkUrl":"http://10.0.2.2:4566/bolui-releases/android/999/app.apk","sha256":"%s","notes":"Test"}' "$sha" \
  | docker compose exec -T localstack awslocal s3 cp - s3://bolui-releases/android/latest.json --content-type application/json
```

Settings → Check for updates offers 9.9.9; Download asks for "Install unknown apps" the first time, then
the Android confirm screen. A wrong `sha256` in `latest.json` ends with "The download is damaged …";
an APK of another flavor or version ends with "The file is not this BoLui app …" (native ApkCheck).
