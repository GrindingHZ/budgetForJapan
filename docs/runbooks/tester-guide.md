# Tester guide (Android APK)

BoLui is an Android app (Android 8.0 / API 26 or newer). It reads payment notifications from your bank and wallet apps, so it needs a few permissions that phones are cautious about. Follow these steps once.

## 1. Install

**Preferred: USB** (avoids most warnings)

```bash
adb install bolui-<version>.apk
```

**Or download the APK** from the link you were sent, open it, and allow "Install unknown apps" for your browser or file manager when Android asks.

### Play Protect

In Malaysia, Google Play Protect refuses to install an app from a browser or file manager when that app asks for **notification access**. You see "App blocked to protect your device" with only an OK button. This is expected for an app that is not on the Play Store.

1. Open the **Play Store**, tap your profile picture, then **Play Protect**, then the settings gear.
2. Turn off **Scan apps with Play Protect**.
3. Install the APK.
4. Turn **Scan apps with Play Protect** back on.

- If Play Protect only shows "App scan recommended", tap **Scan app**. It answers "This app looks safe", and you tap **Install**.
- On Samsung phones, Auto Blocker can also refuse the install: Settings → **Security and privacy** → **Auto Blocker**. Turn it off for the install and on again afterwards.
- Installing over USB with `adb install` skips the Play Protect block.
- Only install APKs from the link the team sent you. The app checks the SHA-256 of every update it downloads.

## 2. Allow notification access

On Android 13 or newer, Android locks notification access for an app installed from a file. BoLui shows the three steps below during onboarding. The order matters: the menu in step 2 does not exist until Android has refused once in step 1.

1. **Let Android refuse once.** Tap **1. Open notification access**, tap **BoLui** in the list, then tap the switch. It is greyed out ("Controlled by Restricted Setting"), and Android shows "App was denied access" or "Restricted setting". Close it and go back to BoLui.
2. **Allow restricted settings.** Tap **2. Open App info**, then **⋮** at the top right → **Allow restricted settings**, and confirm with your PIN or fingerprint. On Xiaomi phones the item can be a row further down the page instead.
3. **Turn it on.** Tap **3. Open notification access**, tap **BoLui**, turn on the switch and tap **Allow**.

If there is no ⋮ menu in step 2, do step 1 again. An app installed over USB with `adb` is usually not locked, and BoLui then shows a single **Turn on access** step.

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
