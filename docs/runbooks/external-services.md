# External services

Local secrets live in the root `.env` (git-ignored); on AWS they live in Secrets Manager. After editing `.env`, run `docker compose up -d api`.

## GitHub

Repository: `github.com/GrindingHZ/budgetForJapan`.

1. Settings → Actions → allow actions. Each push runs `ci`; its `all-green` job is the required check.
2. Run the `labels` workflow once.
3. Create the environments `dev` and `prod`; add a required reviewer to `prod`.
4. Turn on secret scanning with push protection.
5. Add branch protection on `main` once changes go through pull requests.

## Clerk (sign-in)

The development instance is set up: email code and Google are on, passwords are off, and `com.clerk.flutter://callback` is an allowed redirect. For another instance:

1. Create the application with **Email verification code** and **Google** on, and **Password** off.
2. Configure → Native applications: turn on the Native API and allow the redirect `com.clerk.flutter://callback`.
3. Put the secret key in `.env` (`CLERK_SECRET_KEY`) and the publishable key in `apps/mobile/env/local.json` (`CLERK_PUBLISHABLE_KEY`).

The Clerk CLI can do the same: `npx -y clerk@latest auth login`, `link --app <app id>`, `env pull --print`, and `config patch` / `api /redirect_urls` for the settings.

Test emails such as `you+clerk_test@example.com` accept the code `424242`.

**Webhook** (needs a public URL): Configure → Webhooks → endpoint `https://<api host>/v1/webhooks/clerk` with `user.created`, `user.updated` and `user.deleted`; put the signing secret in `CLERK_WEBHOOK_SECRET`.

**Production**: create the production instance with `npx -y clerk@latest deploy`. Google then needs your own OAuth client: in Google Cloud, create a *Web application* OAuth client with the redirect URI Clerk shows, and paste its id and secret into Clerk.

## Anthropic (AI)

1. In the Anthropic console, add credit, set a monthly spend limit and create an API key.
2. Set `ANTHROPIC_API_KEY` in `.env`. Without it the API uses a built-in fake.
3. Check the real API once: `cd services/api && RUN_AI_CONTRACT=1 ANTHROPIC_API_KEY=… npx jest src/modules/ai/__tests__/anthropic.contract.spec.ts`.

## Firebase (push)

The dev and staging apps share a `bolui-dev` project; prod uses `bolui-prod`.

1. Create the project and add Android apps `my.bolui.app.dev` and `my.bolui.app.staging`.
2. Copy `google-services.json` to `apps/mobile/android/app/src/dev/` and `src/staging/`.
3. Project settings → Service accounts → generate a key, then add it to `.env` on one line:
   `echo "FCM_SERVICE_ACCOUNT_JSON='$(jq -c . key.json)'" >> .env`
4. Run the app with push on: `fvm flutter run --flavor dev --dart-define-from-file=env/local.json --dart-define=FCM_ENABLED=true`.

For prod, add `my.bolui.app` to `bolui-prod`, put its file in `src/prod/`, and its service-account key in Secrets Manager.

## Android release key

Every release must use the same key, or installed apps can't update.

1. `keytool -genkeypair -v -keystore ~/bolui-release.jks -alias bolui -keyalg RSA -keysize 4096 -validity 10000`, then back the file up.
2. Local release builds read `apps/mobile/android/key.properties` (`storeFile`, `storePassword`, `keyAlias`, `keyPassword`).
3. For CI, add the secrets `ANDROID_KEYSTORE_BASE64` (`base64 -i ~/bolui-release.jks`), `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS` and `ANDROID_KEY_PASSWORD`.

## AWS

Full steps: [deploy AWS](deploy-aws.md). In short:

1. Enable the opt-in region **ap-southeast-5** (Malaysia).
2. Request an ACM certificate in that region for `api-dev.<domain>`.
3. `cd infra/cdk && npm ci && npx cdk bootstrap`, then `npx cdk deploy --all -c env=dev -c account=<id> -c domain=<domain> -c certificateArn=<arn> -c githubRepo=GrindingHZ/budgetForJapan -c apiDesiredCount=0`.
4. Fill the secret `bolui-dev/app` with `CLERK_SECRET_KEY`, `ANTHROPIC_API_KEY` and `FCM_SERVICE_ACCOUNT_JSON` (plus `CLERK_WEBHOOK_SECRET` if used).
5. Set the GitHub variable `AWS_DEPLOY_ROLE_ARN_DEV`, run the `deploy` workflow, then deploy again without `apiDesiredCount=0`.
6. Point `api-dev.<domain>` at the load balancer and set `API_BASE_URL` in `apps/mobile/env/staging.json`.

## GitHub secrets and variables

| Name                                                                                                | Kind     | Used by        |
| --------------------------------------------------------------------------------------------------- | -------- | -------------- |
| `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD` | secret   | release-mobile |
| `CLERK_PUBLISHABLE_KEY_PROD`                                                                        | secret   | release-mobile |
| `API_BASE_URL_PROD`                                                                                 | variable | release-mobile |
| `AWS_DEPLOY_ROLE_ARN_DEV`, `AWS_DEPLOY_ROLE_ARN_PROD`                                               | variable | deploy         |
| `AWS_RELEASE_ROLE_ARN`                                                                              | variable | release-mobile |

## Real-phone checks before a release

- Capture keeps working after 12 hours idle on a Xiaomi/HyperOS phone (Autostart on, battery unrestricted) and after a reboot on a Samsung phone.
- A real RM 1 payment from Maybank and from Touch 'n Go is captured correctly.
- Collect at least 5 real Grab and Google Wallet notifications into `apps/mobile/test/fixtures/`; their formats are still assumed.
- Installing the release APK over the previous one keeps data and tracking.
