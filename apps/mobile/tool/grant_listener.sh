#!/usr/bin/env bash
# Grants notification access to the dev app without the Settings screen
# (spec 15.2, E2E suite). Run it after the app is installed and before a
# Patrol run; docs/runbooks/e2e-emulator.md.
#
#   tool/grant_listener.sh            # the dev flavor (my.bolui.app.dev)
#   APP_ID=my.bolui.app.staging tool/grant_listener.sh
#   ADB_SERIAL=emulator-5556 tool/grant_listener.sh
set -euo pipefail

APP_ID="${APP_ID:-my.bolui.app.dev}"
LISTENER="my.bolui.app.listener.ExpenseNotificationListener"
ANDROID_SDK="${ANDROID_HOME:-$HOME/Library/Android/sdk}"
ADB="${ADB:-$(command -v adb 2>/dev/null || echo "$ANDROID_SDK/platform-tools/adb")}"
adb_() {
  if [[ -n "${ADB_SERIAL:-}" ]]; then "$ADB" -s "$ADB_SERIAL" "$@"; else "$ADB" "$@"; fi
}

if ! adb_ shell pm path "$APP_ID" >/dev/null 2>&1; then
  echo "error: $APP_ID is not installed (fvm flutter build apk --flavor dev --debug ... && adb install)" >&2
  exit 1
fi

adb_ shell cmd notification allow_listener "$APP_ID/$LISTENER"
# Android 13+: the app may post the "Payment tracking stopped" alert.
adb_ shell pm grant "$APP_ID" android.permission.POST_NOTIFICATIONS 2>/dev/null || true

# The secure setting is written asynchronously: wait up to 10 s.
for _ in 1 2 3 4 5 6 7 8 9 10; do
  if adb_ shell settings get secure enabled_notification_listeners | grep -q "$APP_ID/$LISTENER"; then
    echo "notification access granted: $APP_ID/$LISTENER"
    exit 0
  fi
  sleep 1
done
echo "error: notification access not granted for $APP_ID" >&2
exit 1
