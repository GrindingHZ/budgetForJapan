# Tester guide (Android APK)

Saku is an Android app (Android 8.0 / API 26 or newer). It reads payment notifications from your bank and wallet apps, so it needs a few permissions that phones are cautious about. Follow these steps once.

## 1. Install

**Preferred: USB** (avoids most warnings)

```bash
adb install saku-<version>.apk
```

**Or download the APK** from the link you were sent, open it, and allow "Install unknown apps" for your browser or file manager when Android asks.

### Play Protect warning

Google Play Protect may warn about, or block, apps that ask for **notification access** when they come from a browser or a chat app (we saw this with Koban). This is expected for a test build that is not on the Play Store.

- If you see "App blocked to protect your device" or "Unsafe app blocked", tap **More details → Install anyway**.
- If there is no "Install anyway" button, install over USB with `adb install` instead, or turn off Play Protect for the install (Play Store → profile → Play Protect → settings) and turn it back on afterwards.
- Only install APKs from the link the team sent you. The app checks the SHA-256 of every update it downloads.

## 2. Allow notification access

During onboarding Saku opens **Settings → Notification access** (on some phones: Device & app notifications). Turn on **Saku**. Without this, payments cannot be captured.

If the switch is greyed out ("Restricted setting") on Android 13 or newer:

1. Open **Settings → Apps → Saku**.
2. Tap the **⋮** menu (top right) → **Allow restricted settings**, and confirm.
3. Go back and turn on notification access.

## 3. Keep it running (battery)

Phone battery savers stop background apps, and then payments are missed.

- **All phones**: Settings → Apps → Saku → Battery → **Unrestricted** (or "Don't optimise").
- **Xiaomi / Redmi / POCO (MIUI, HyperOS)**: Settings → Apps → Manage apps → Saku → **Autostart: on**, and Battery saver → **No restrictions**. In the recent-apps screen, long-press Saku and tap the lock icon.
- **Samsung (One UI)**: Settings → Battery → Background usage limits → remove Saku from "Sleeping apps" and "Deep sleeping apps", and add it to **Never sleeping apps**.
- **Oppo / Realme / Vivo**: Settings → Battery → Saku → allow background activity and auto-launch.
- **Huawei**: Settings → Battery → App launch → Saku → Manage manually, with all three switches on.

## 4. If capture stops: Force stop and reopen

If new payments stop appearing:

1. Open **Settings → Apps → Saku → Force stop**.
2. Open Saku again. The listener reconnects on start.
3. If that does not help, turn notification access **off and on again** for Saku.
4. Check **Settings → Notification log** in Saku to see what it received.

Do **not** force stop Saku during normal use. While it is stopped, it captures nothing.

## 5. Updates

Saku checks for updates once a day and shows **Update available**. Tap it, and allow "Install unknown apps" for Saku the first time. The update keeps your data.

## 6. Reporting a bug

Use the "Bug report" issue template. Include the steps, what you expected, what happened, the app version (Settings → About) and the environment (staging or prod). **Do not paste real notification text with balances or account numbers.** Describe it instead, or mask the numbers.
