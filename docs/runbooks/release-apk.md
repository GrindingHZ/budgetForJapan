# Release the Android APK

Covers spec 15.6, TR-UPD-01 and TR-VC-14/15. The workflow is `.github/workflows/release-mobile.yml`.

## How a release happens

1. Conventional Commits land on `main`. release-please keeps a release PR open for `apps/mobile` (title `chore(release): release mobile X.Y.Z`). It updates `apps/mobile/CHANGELOG.md` and the `version:` in `pubspec.yaml`.
2. Before merging, check that `pubspec.yaml` reads `version: X.Y.Z+N`, where **N (versionCode) is higher than the last release**. If release-please did not bump `+N`, push a commit to the release PR that does.
3. Merge the release PR. release-please tags `mobile-vX.Y.Z` and creates the GitHub Release. It then calls `release-mobile.yml` with the tag (a tag pushed by hand also triggers it).
4. The workflow:
   - checks that the tag matches the pubspec `versionName`;
   - writes `android/key.properties` and the keystore from secrets (they are never in git);
   - writes `env/prod.json` from CI variables (TR-NET-01);
   - runs `flutter build apk --release --flavor prod --dart-define-from-file=env/prod.json`;
   - computes the SHA-256;
   - uploads `s3://<releases bucket>/android/<versionCode>/bolui-<versionName>.apk` (and `sha256.txt`). It refuses to overwrite an existing versionCode;
   - **only then** writes `android/latest.json`, so a half-finished upload is never offered:
     ```json
     {
       "versionCode": 12,
       "versionName": "1.2.0",
       "apkUrl": "https://…/android/12/bolui-1.2.0.apk",
       "sha256": "…",
       "notes": "…"
     }
     ```
   - attaches the APK to the GitHub Release.

The self-updater reads `latest.json` once a day. Before installing, it checks the SHA-256, the package name and the version code (TR-UPD-01).

## One-time setup

| Where                                 | Name                                                                     | Value                                                 |
| ------------------------------------- | ------------------------------------------------------------------------ | ----------------------------------------------------- |
| GitHub environment `prod` → secrets   | `ANDROID_KEYSTORE_BASE64`                                                | `base64 -i release.jks`                               |
|                                       | `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD` | release key                                           |
|                                       | `CLERK_PUBLISHABLE_KEY_PROD`                                             | Clerk production publishable key                      |
| GitHub environment `prod` → variables | `AWS_RELEASE_ROLE_ARN`                                                   | output `ReleaseRoleArn` of stack `bolui-prod-releases` |
|                                       | `API_BASE_URL_PROD`                                                      | `https://api.<domain>`                                |

- Keep the release keystore in AWS Secrets Manager or a password manager as well. If it is lost, existing installs can never update.
- Register the SHA-1 of **both** the debug and the release key in the Google OAuth Android client (spec 15.6):
  `keytool -list -v -keystore release.jks -alias <alias>`.
- `apps/mobile/android/app/build.gradle.kts` must read `android/key.properties` for the release signing config. The file is git-ignored.

## Manual release (no GitHub yet)

```bash
cd apps/mobile
fvm flutter build apk --release --flavor prod --dart-define-from-file=env/prod.json
shasum -a 256 build/app/outputs/flutter-apk/app-prod-release.apk
aws s3 cp build/app/outputs/flutter-apk/app-prod-release.apk s3://<bucket>/android/<code>/bolui-<name>.apk \
  --content-type application/vnd.android.package-archive
# write latest.json last
aws s3 cp latest.json s3://<bucket>/android/latest.json --content-type application/json --cache-control "no-cache, max-age=0"
```

## Roll back

Write the previous release's `latest.json` back. Only a **higher** versionCode is offered, so a real rollback means building the old code again as a new versionCode (a hotfix through a PR and a patch release, TR-VC-16).
