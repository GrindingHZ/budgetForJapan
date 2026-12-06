# External services

Local secrets live in the root `.env` (git-ignored); in production they live in the Render dashboard. After editing `.env`, run `docker compose up -d api`.

## GitHub

Repository: `github.com/GrindingHZ/budgetForJapan`.

1. Settings → Actions → allow actions. Each push runs `ci`; its `all-green` job is the required check.
2. Run the `labels` workflow once.
3. Create the environment `prod` (used by the release workflow).
4. Turn on secret scanning with push protection.
5. Add branch protection on `main` once changes go through pull requests.

## Clerk (sign-in)

The development instance is set up: email code is on, passwords are off. The app signs in only with email codes ([ADR 0023](../adr/0023-email-code-sign-in-only.md)). For another instance:

1. Create the application with **Email verification code** on, and **Password** and all social connections off.
2. Configure → Native applications: turn on the Native API.
3. Put the secret key in `.env` (`CLERK_SECRET_KEY`) and the publishable key in `apps/mobile/env/local.json` (`CLERK_PUBLISHABLE_KEY`).

The Clerk CLI can do the same: `npx -y clerk@latest auth login`, `link --app <app id>`, `env pull --print`, and `config patch` / `api /redirect_urls` for the settings.

Test emails such as `you+clerk_test@example.com` accept the code `424242`.

**Webhook** (needs a public URL): Configure → Webhooks → endpoint `https://<api host>/v1/webhooks/clerk` with `user.created`, `user.updated` and `user.deleted`; put the signing secret in `CLERK_WEBHOOK_SECRET`.

**Production**: create the production instance with `npx -y clerk@latest deploy`, with the same settings.

## AI: ILMU and Anthropic

ILMU is the main provider when its key is set, and Claude answers what ILMU does not ([ADR 0026](../adr/0026-ilmu-main-ai-provider.md)). With one key, that provider works alone. With neither, the API uses a built-in fake.

**ILMU**

1. In the ILMU console (`console.ilmu.ai`), add credit and create an API key. A new account starts with a small credit; when it runs out, ILMU answers 429 and every request goes to Claude.
2. Set `ILMU_API_KEY` in `.env`.
3. In production, set it only after the app version whose privacy text names ILMU is released.

**Anthropic**

1. In the Anthropic console, add credit, set a monthly spend limit and create an API key.
2. Set `ANTHROPIC_API_KEY` in `.env`.
3. Check the real API once: `cd services/api && RUN_AI_CONTRACT=1 ANTHROPIC_API_KEY=… npx jest src/modules/ai/__tests__/anthropic.contract.spec.ts`.

The API logs which provider it started with (`Capture extractor: ILMU …, fallback Anthropic …`), one `ai_call` line per request, and `ai_fallback` each time Claude takes over.

## Android release key

Every release must use the same key, or installed apps can't update.

1. `keytool -genkeypair -v -keystore ~/bolui-release.jks -alias bolui -keyalg RSA -keysize 4096 -validity 10000`, then back the file up.
2. Local release builds read `apps/mobile/android/key.properties` (`storeFile`, `storePassword`, `keyAlias`, `keyPassword`).
3. For CI, add the secrets `ANDROID_KEYSTORE_BASE64` (`base64 -i ~/bolui-release.jks`), `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS` and `ANDROID_KEY_PASSWORD`.

## Hosting

The API runs on Render with a Supabase database and photo storage: [deploy](deploy-render.md).

## GitHub secrets and variables

| Name                                                                                                | Kind     | Used by        |
| --------------------------------------------------------------------------------------------------- | -------- | -------------- |
| `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD` | secret   | release-mobile |
| `CLERK_PUBLISHABLE_KEY_PROD`                                                                        | secret   | release-mobile |
| `API_BASE_URL_PROD`                                                                                 | variable | release-mobile |

## Real-phone checks before a release

- Capture keeps working after 12 hours idle on a Xiaomi/HyperOS phone (Autostart on, battery unrestricted) and after a reboot on a Samsung phone.
- A real RM 1 payment from Maybank and from Touch 'n Go is captured correctly.
- Collect at least 5 real Grab and Google Wallet notifications into `apps/mobile/test/fixtures/`; their formats are still assumed.
- Installing the release APK over the previous one keeps data and tracking.
