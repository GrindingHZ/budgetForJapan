# Release the Android app

Releases are GitHub Releases on `GrindingHZ/budgetForJapan`. Each one carries the signed APK and `latest.json`, which the in-app updater reads from `https://github.com/GrindingHZ/budgetForJapan/releases/latest/download/latest.json`.

## Before the first release

Add these in GitHub → Settings → Secrets and variables → Actions (environment `prod`):

| Name | Kind | Value |
| --- | --- | --- |
| `ANDROID_KEYSTORE_BASE64` | secret | `base64 -i ~/bolui-release.jks` |
| `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD` | secret | From the release key ([external services](external-services.md#android-release-key)) |
| `CLERK_PUBLISHABLE_KEY_PROD` | secret | Clerk production publishable key |
| `API_BASE_URL_PROD` | variable | The Render API URL |

Keep the release keystore backed up. If it's lost, installed apps can't take updates.

## Each release

1. Merge the **release mobile** pull request that release-please keeps open. It bumps `version` in `apps/mobile/pubspec.yaml` and writes the changelog.
   The versionCode (the number after `+`) must go up every release.
2. That tags `mobile-vX.Y.Z` and runs `release-mobile`, which:
   - builds the prod APK against `API_BASE_URL_PROD`, signed with the release key;
   - attaches `bolui-X.Y.Z.apk` to the GitHub Release;
   - attaches `latest.json` (version, APK link, SHA-256, notes) last.
3. Installed apps offer the update within a day. New users download the APK from the release page.

To release by hand, push a tag that matches the pubspec version: `git tag mobile-v0.2.0 && git push origin mobile-v0.2.0`.
