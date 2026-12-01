# Fake Bank (debug-only notification simulator)

Real bank apps do not run on an emulator. Fake Bank is a small Kotlin app that pretends to be
each payment app and posts their notifications, so BoLui's real listener, queue, parser and
duplicate checks can be tested end to end (spec 15.3, TR-SIM-01..03).

**Debug only. Never distribute it.** Each flavor uses the application id of a real app. It is
signed with the local debug key, and the release build type is disabled.

| Flavor | Application id (real app) | Label | Templates |
| --- | --- | --- | --- |
| `maybank` | `com.maybank2u.life` | Maybank (Fake) | 7 |
| `tng` | `my.com.tngdigital.ewallet` | Touch 'n Go (Fake) | 6 |
| `grab` | `com.grabtaxi.passenger` | Grab (Fake) | 2 |
| `gwallet` | `com.google.android.apps.walletnfcrel` | Google Wallet (Fake) | 1 |
| `generic` | `dev.fakebank.generic` | Generic Bank (Fake) | 2 (tests the generic rule) |

> A flavor **cannot be installed on a device where the real app is installed**. The package
> names are the same and the signatures differ, so `adb install` fails with
> `INSTALL_FAILED_UPDATE_INCOMPATIBLE`. Use an emulator, or a test phone without those apps.
> Also uninstall the fake before you install the real app.

## Build

Requirements: JDK 17, Android SDK (`local.properties` with `sdk.dir=...`, or `ANDROID_HOME`).
The Gradle wrapper (8.13, AGP 8.13, Kotlin 2.2) is included. There are no AndroidX
dependencies; the app uses only platform APIs.

```bash
cd apps/fake_bank
./gradlew assembleDebug          # all five APKs
./gradlew assembleMaybankDebug   # one flavor
./gradlew testDebugUnitTest      # JVM unit tests, all flavors (or testMaybankDebugUnitTest)
```

APKs: `app/build/outputs/apk/<flavor>/debug/app-<flavor>-debug.apk`.

## Install and grant notifications

```bash
for f in maybank tng grab gwallet generic; do
  adb install -r app/build/outputs/apk/$f/debug/app-$f-debug.apk
done

# Android 13+: allow notifications without tapping the dialog
for p in com.maybank2u.life my.com.tngdigital.ewallet com.grabtaxi.passenger \
         com.google.android.apps.walletnfcrel dev.fakebank.generic; do
  adb shell pm grant $p android.permission.POST_NOTIFICATIONS
done
```

You can also open each app once and accept the notification prompt.

## Run with sim-worker

1. Start the worker: `make up` (docker compose service `sim-worker` on port 7070), or
   `cd services/sim-worker && npm ci && npm run dev`.
2. Point Fake Bank at the worker (TR-NET-05):
   * Emulator: keep the default `http://10.0.2.2:7070`.
   * USB phone: run `adb reverse tcp:7070 tcp:7070` and set `http://localhost:7070`.
   Clear-text HTTP is allowed only for `10.0.2.2`, `localhost` and `127.0.0.1`
   (`res/xml/network_security_config.xml`).
3. In each flavor, tap **Start poller**. A foreground service (type `specialUse`) long-polls
   `GET {workerUrl}/v1/outbox/{packageName}?wait=25`. It posts each item with
   `NotificationManager.notify` (BigTextStyle: title + text), then calls
   `POST /v1/outbox/{id}/ack`.
   * `repeat: 2`: the same notification (same tag and id) is posted twice, 400 ms apart (TC-CAP-11).
   * `groupSummary: true`: the item is put in a group and a group summary is posted too (TC-CAP-10).
   * If notifications are blocked or the post fails, the item is not acked. The worker delivers
     it again after its lease (30 s).
   * You can start the poller from a script (optionally setting the URL):
     `adb shell am start -n com.maybank2u.life/dev.fakebank.MainActivity --ez autostart true --es worker_url http://10.0.2.2:7070`
4. Play a scenario: `make sim SCENARIO=morning` (or `cd services/sim-worker && npm run sim -- morning`).

The service's own ongoing notification ("Simulator poller is on") is also posted from the
imitated package. It never changes and has no amount, so BoLui logs it at most once as
"no rule matched" and never makes a card from it.

## Manual screen (TR-SIM-03)

Every flavor opens a small screen with these controls:

* Worker URL field (saved in shared preferences) and **Start/Stop poller**, with the poller status.
* Template picker. It lists only the Appendix C templates of this flavor's app.
* Fields for amount, merchant, name, ref and last 4. A field shows only when the template uses it.
  A preview shows the text that will be posted.
* **Post twice (repeat: 2)** and **Add group summary** checkboxes, and **Post**. Post works
  locally, without the worker.

The templates in `Templates.kt` mirror `services/sim-worker/src/templates.ts`. Keep them in
step; both test suites check the same expected texts.

## Layout

```
app/src/main/java/dev/fakebank/
  Templates.kt           Appendix C templates + rendering
  Outbox.kt              OutboxItem, JSON parsing, HttpURLConnection worker client
  NotificationPoster.kt  BigTextStyle notify, repeat, group summary
  PollerService.kt       foreground long-poll loop (post, then ack)
  MainActivity.kt        manual screen
  Prefs.kt               worker URL
app/src/test/java/dev/fakebank/   JUnit: template rendering, outbox JSON parsing, URLs
```
