# Tester guide (Android APK)

BoLui is an Android app (Android 8.0 / API 26 or newer). It reads payment notifications from your bank and wallet apps, so it needs a few permissions that phones are cautious about. Follow these steps once.

## 1. Install

**Preferred: USB** (avoids most warnings)

```bash
adb install bolui-<version>.apk
```

**Or download the APK** from the link you were sent, open it, and allow "Install unknown apps" for your browser or file manager when Android asks.

### Play Protect warning

Google Play Protect may warn about, or block, apps that ask for **notification access** when they come from a browser or a chat app (we saw this with Koban). This is expected for a test build that is not on the Play Store.

- If you see "App blocked to protect your device" or "Unsafe app blocked", tap **More details → Install anyway**.
- If there is no "Install anyway" button, install over USB with `adb install` instead, or turn off Play Protect for the install (Play Store → profile → Play Protect → settings) and turn it back on afterwards.
- Only install APKs from the link the team sent you. The app checks the SHA-256 of every update it downloads.

## 2. Allow notification access

During onboarding BoLui opens **Settings → Notification access** (on some phones: Device & app notifications). Turn on **BoLui**. Without this, payments cannot be captured.

If the switch is greyed out ("Restricted setting") on Android 13 or newer:

1. Open **Settings → Apps → BoLui**.
2. Tap the **⋮** menu (top right) → **Allow restricted settings**, and confirm.
3. Go back and turn on notification access.

## 3. Keep it running (battery)

Phone battery savers stop background apps, and then payments are missed.

- **All phones**: Settings → Apps → BoLui → Battery → **Unrestricted** (or "Don't optimise").
- **Xiaomi / Redmi / POCO (MIUI, HyperOS)**: Settings → Apps → Manage apps → BoLui → **Autostart: on**, and Battery saver → **No restrictions**. In the recent-apps screen, long-press BoLui and tap the lock icon.
- **Samsung (One UI)**: Settings → Battery → Background usage limits → remove BoLui from "Sleeping apps" and "Deep sleeping apps", and add it to **Never sleeping apps**.
- **Oppo / Realme / Vivo**: Settings → Battery → BoLui → allow background activity and auto-launch.
- **Huawei**: Settings → Battery → App launch → BoLui → Manage manually, with all three switches on.

## 4. If capture stops: Force stop and reopen

If new payments stop appearing:

1. Open **Settings → Apps → BoLui → Force stop**.
2. Open BoLui again. The listener reconnects on start.
3. If that does not help, turn notification access **off and on again** for BoLui.
4. Check the **Notification log** in BoLui to see what it received. It is in Developer options: **Me → Settings → About BoLui**, tap **Version** 7 times, then **Settings → Developer options**.

Do **not** force stop BoLui during normal use. While it is stopped, it captures nothing.

## 5. Updates

BoLui checks for updates once a day and shows **Update available**. Tap it, and allow "Install unknown apps" for BoLui the first time. The update keeps your data.

## 6. Reporting a bug

Use the "Bug report" issue template. Include the steps, what you expected, what happened, the app version (Me → Settings → About BoLui) and whether it was the dev or the released app. **Do not paste real notification text with balances or account numbers.** Describe it instead, or mask the numbers.
