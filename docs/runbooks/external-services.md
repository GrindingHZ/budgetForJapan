# Setting up the external services

BoLui runs fully on a laptop with stand-ins (`AUTH_MODE=dev`, `AI_PROVIDER=fake`, no push). This runbook
switches each stand-in for the real service, one at a time. Do them in this order: each step works on its
own, and later steps (AWS) reuse the keys from earlier ones.

| # | Service | What it turns on | Cost |
|---|---|---|---|
| 1 | GitHub | CI on every push, releases | Free for public repos |
| 2 | Clerk | Google and email-code sign-in (spec 2, TR-AUT-01) | Free tier |
| 3 | Anthropic | Real AI category guesses and monthly summaries (spec 14) | Pay per use |
| 4 | Firebase | Push notifications (spec 7.5) | Free (FCM) |
| 5 | Android release key | Signed release APKs and the self-updater (15.6) | Free |
| 6 | AWS | Hosted API, database, photos, jobs (15.5) | Paid |

All secrets go in the root `.env` (git-ignored) for local use, and in AWS Secrets Manager / GitHub secrets
for hosted use. Never commit them; `gitleaks` checks every push.

```bash
cp .env.example .env   # once; then edit .env for each step below
```

After editing `.env`, recreate the API so it reads the new values: `docker compose up -d api`.

---

## 1. GitHub

The code is at `github.com/GrindingHZ/budgetForJapan`, branch `main`.

1. **Actions**: Settings → Actions → General → allow all actions. Every push now runs `ci` (lint, tests,
   contract check, gitleaks) and ends with one check named `all-green`.
2. **Labels**: run the `labels` workflow once (Actions → labels → Run workflow) to create the labels in
   `.github/labels.yml`.
3. **Environments**: Settings → Environments → create `dev` and `prod`. Add yourself as a required reviewer
   on `prod`.
4. **Branch protection** (only when you stop committing straight to `main`, ADR 0007): Settings → Branches →
   rule for `main`: require a pull request, 1 approval, status check `all-green`, linear history, squash only.
5. **Secret scanning**: Settings → Code security → turn on secret scanning and push protection.
6. Later steps add secrets and variables here (Settings → Secrets and variables → Actions). The full list is
   at the end of this runbook.

Check: Actions tab shows a green `ci` run for the latest commit.

---

## 2. Clerk (sign-in)

You need one **development** instance now and a **production** instance before release (TR-NET-06).

### Create the instance
1. Sign up at clerk.com → Create application → name it `BoLui`.
2. Sign-in options: turn on **Email** with **Email verification code**, and **Google**. Turn **Password off**
   (BR-ACC-02: no passwords).
3. Configure → **Native applications** → turn on the **Native API** (the Flutter SDK needs it).
4. Configure → Native applications → **Allowlist for mobile SSO redirect** → add
   `com.clerk.flutter://callback` (the in-app Google sign-in stops there, ADR 0016).

### Copy the keys
Configure → **API keys**:
- Publishable key `pk_test_…` → for the app.
- Secret key `sk_test_…` → for the API.
- **JWKS public key** (PEM) → for the API (lets it check tokens without calling Clerk).

### Wire them in
1. Root `.env`:
   ```dotenv
   AUTH_MODE=clerk
   CLERK_SECRET_KEY=sk_test_...
   # PEM on one line, newlines written as \n
   CLERK_JWT_KEY=-----BEGIN PUBLIC KEY-----\nMIIBIjANBgkq...\n-----END PUBLIC KEY-----
   # Leave empty for the Android app (its tokens carry no azp). Fill only if a web app is added.
   CLERK_AUTHORIZED_PARTIES=
   ```
   `AUTH_MODE=clerk` turns off "Sign in as a seeded user". Keep `AUTH_MODE=dev` if you still want it.
2. `apps/mobile/env/local.json`: set `"CLERK_PUBLISHABLE_KEY": "pk_test_..."` (publishable keys are not
   secret, TR-NET-01).
3. Re-seed so the 10 personas also exist in Clerk (TR-SEED-04):
   ```bash
   CLERK_SECRET_KEY=sk_test_... make seed
   ```
   Each persona signs in as `<username>+clerk_test@example.com`; Clerk test mode accepts the code **424242**.
4. `docker compose up -d api`, then `make mobile-run`.

### Webhook (account deletion from the Clerk side)
Clerk must reach the API over the internet, so this is for AWS, or locally through a tunnel
(`cloudflared tunnel --url http://localhost:3000` or `ngrok http 3000`).
1. Configure → **Webhooks** → Add endpoint `https://<api host>/v1/webhooks/clerk`.
2. Events: `user.created`, `user.updated`, `user.deleted`.
3. Copy the **Signing secret** `whsec_…` → `.env` `CLERK_WEBHOOK_SECRET=whsec_...`.

### Google in production
The development instance uses Clerk's shared Google credentials, so Google works with no extra setup.
For the production instance:
1. Google Cloud console → APIs & Services → OAuth consent screen (External, app name BoLui).
2. Credentials → Create OAuth client → **Web application**. Authorized redirect URI: the one Clerk shows in
   SSO connections → Google → "Use custom credentials".
3. Paste the client id and secret into Clerk. (The Android SHA-1 clients in TR-NET-06 are only needed if the
   app later switches to native Google sign-in instead of the in-app browser.)

Check: on the emulator, Me → Account → Sign in → Email → `meiling+clerk_test@example.com` → code 424242 →
Home shows meiling's synced payments. In `AUTH_MODE=clerk` the "Sign in as a seeded user" list is hidden
(the dev route does not exist); switch back with `AUTH_MODE=dev` in `.env` and `docker compose up -d api`.

The CLI can do the dashboard steps for you: `npx -y clerk@latest auth login`, then
`npx -y clerk@latest link --app <app id>`, `npx -y clerk@latest env pull --print` (copy the two keys as above),
`npx -y clerk@latest config patch --json '{"auth_password":{"enabled":false,"required":false}}'` and
`npx -y clerk@latest api /redirect_urls -d '{"url":"com.clerk.flutter://callback"}'`.

**Troubleshooting: "Send code" spins forever on the emulator.** The emulator lost DNS (common after the Mac
sleeps or changes network): `adb shell ping -c1 google.com` says `unknown host`. Cold-boot it so it takes the
Mac's current DNS: `adb emu kill`, then `emulator -avd Medium_Phone_API_36 -no-snapshot-load`. Don't force
`-dns-server 8.8.8.8` on networks that block public DNS (campus and some ISP networks do). A cold boot drops
apps installed after the last saved snapshot, so reinstall the dev app and Fake Bank (`make mobile-apk`,
`make fake-bank`, `make grant-listener`).

---

## 3. Anthropic (AI)

1. console.anthropic.com → create an organisation → Billing → add credit.
2. Settings → **Limits** → set a monthly spend limit (Appendix F: the cost alarm for the hackathon).
3. API keys → Create key `bolui-local`.
4. Root `.env`:
   ```dotenv
   AI_PROVIDER=anthropic
   ANTHROPIC_API_KEY=sk-ant-...
   ```
   The models are already set: `claude-haiku-5-5` for category guesses, `claude-opus-5-5` for insights.
5. `docker compose up -d api`.
6. One manual contract run against the real API (spec 16, P4):
   ```bash
   cd services/api
   RUN_AI_CONTRACT=1 ANTHROPIC_API_KEY=sk-ant-... npx jest src/modules/ai/__tests__/anthropic.contract.spec.ts
   ```

Check: as `kev.new`, a notification for a shop nobody has seen (e.g. `make sim SCENARIO=cold-start`) shows a
**Suggested** chip from Claude; and
```bash
curl -XPOST localhost:3000/v1/dev/insights/2026-10/generate -H 'X-Dev-User: danieltan' -H 'X-App-Env: dev' -H 'X-App-Version: 1'
curl localhost:3000/v1/insights/2026-10 -H 'X-Dev-User: danieltan' -H 'X-App-Env: dev' -H 'X-App-Version: 1'
```
returns a summary written by Claude (`summarySource: "ai"`, a template is used if Claude's text fails the
checks in TR-AI-12).

Use a separate key per environment (`bolui-dev`, `bolui-prod`) so one can be revoked alone.

---

## 4. Firebase (push notifications)

Spec 12.8: the dev and staging apps use a **dev** Firebase project, prod uses a **prod** project.

### Dev project
1. console.firebase.google.com → Add project → `bolui-dev` (Analytics not needed).
2. Project overview → **Add app → Android**:
   - package name `my.bolui.app.dev` → Register → download `google-services.json`;
   - add a second Android app `my.bolui.app.staging` the same way and download the file again (it now lists
     both apps).
3. Put the file in both flavor folders:
   ```bash
   cp ~/Downloads/google-services.json apps/mobile/android/app/src/dev/google-services.json
   cp ~/Downloads/google-services.json apps/mobile/android/app/src/staging/google-services.json  # git-ignored
   ```
   The Gradle build applies the Google Services plugin only when such a file exists; a flavor without it
   still builds.
4. Server key: Project settings → **Service accounts** → Generate new private key → a JSON file. Put it in
   `.env` on one line, in single quotes:
   ```bash
   echo "FCM_SERVICE_ACCOUNT_JSON='$(jq -c . ~/Downloads/bolui-dev-firebase-adminsdk.json)'" >> .env
   ```
   Keep that JSON file out of the repo (it is a real credential).
5. `docker compose up -d api`.
6. Run the app with push on:
   ```bash
   cd apps/mobile
   fvm flutter run --flavor dev --dart-define-from-file=env/local.json --dart-define=FCM_ENABLED=true
   ```
   The emulator must have Google Play (the `Medium_Phone_API_36` image does).

Check: sign in, then
```bash
curl -XPOST localhost:3000/v1/dev/push-test -H 'X-Dev-User: meiling' -H 'X-App-Env: dev' -H 'X-App-Version: 1'
```
shows a notification on the emulator. Then sign in as danieltan on a second emulator and share a payment to
Housemates PJ: meiling gets "Daniel Tan shared a payment: …".

### Prod project
Repeat with project `bolui-prod` and package `my.bolui.app` → `apps/mobile/android/app/src/prod/google-services.json`
(git-ignored; CI writes it from a secret). Its service-account JSON goes in AWS Secrets Manager, not `.env`.

---

## 5. Android release key

Release APKs must always be signed with the same key, or phones cannot update (15.6).

1. Make the key once and back it up somewhere safe (password manager or a vault):
   ```bash
   keytool -genkeypair -v -keystore ~/bolui-release.jks -alias bolui -keyalg RSA -keysize 4096 -validity 10000
   ```
2. Local release builds: create `apps/mobile/android/key.properties` (git-ignored):
   ```properties
   storeFile=/Users/<you>/bolui-release.jks
   storePassword=...
   keyAlias=bolui
   keyPassword=...
   ```
   Then, from `apps/mobile`: `fvm flutter build apk --flavor prod --release --dart-define-from-file=env/prod.json`.
   (Without `key.properties` a release build falls back to the debug key, which phones cannot update from.)
3. CI (`release-mobile.yml`): add GitHub **secrets**
   - `ANDROID_KEYSTORE_BASE64` = output of `base64 -i ~/bolui-release.jks`
   - `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`
4. If Google sign-in ever moves to native: register the SHA-1 of this key
   (`keytool -list -v -keystore ~/bolui-release.jks -alias bolui`) in Google Cloud (TR-NET-06).

---

## 6. AWS (hosted backend)

Full detail is in [deploy-aws.md](deploy-aws.md); this is the order of the first setup.

1. **Account**: create one AWS account per environment (dev, prod), or start with dev only. Turn on MFA for
   the root user and create an admin IAM Identity Center user for yourself.
2. **Region**: ap-southeast-5 (Malaysia) is an opt-in region. Account → AWS Regions → **enable Asia Pacific
   (Malaysia)** before anything else.
3. **Domain**: register or move a domain into Route 53 (or keep DNS elsewhere). You will use
   `api-dev.<domain>` and `api.<domain>`.
4. **Certificate**: Certificate Manager **in ap-southeast-5** → request a public certificate for
   `api-dev.<domain>` → DNS validation → wait for "Issued". Copy its ARN.
5. **Local tools**: `brew install awscli`, then `aws configure sso` and log in.
6. **Bootstrap and first deploy** (no image yet, so 0 tasks):
   ```bash
   cd infra/cdk && npm ci
   export ARGS="-c env=dev -c account=<account id> -c domain=<domain> -c certificateArn=<arn> -c githubRepo=GrindingHZ/budgetForJapan"
   npx cdk bootstrap aws://<account id>/ap-southeast-5
   npx cdk deploy --all $ARGS -c apiDesiredCount=0
   ```
7. **Secrets**: Secrets Manager → `bolui-dev/app` → set `CLERK_SECRET_KEY`, `CLERK_JWT_KEY`,
   `CLERK_WEBHOOK_SECRET`, `ANTHROPIC_API_KEY`, `FCM_SERVICE_ACCOUNT_JSON` (from steps 2–4; use the Clerk
   **production** instance and Firebase **prod** project for prod).
8. **GitHub → AWS** (no stored AWS keys; OIDC): GitHub variable `AWS_DEPLOY_ROLE_ARN_DEV` = the role
   `bolui-dev-deploy-github` shown in the jobs stack outputs.
9. **First image**: GitHub → Actions → `deploy` → Run workflow (environment dev). It builds the API image,
   runs migrations, and deploys.
10. **Start the service**: `npx cdk deploy bolui-dev-api $ARGS` (back to 2 tasks).
11. **DNS**: point `api-dev.<domain>` at the `AlbDnsName` output.
12. **App**: set `apps/mobile/env/staging.json` `API_BASE_URL` to `https://api-dev.<domain>` and its Clerk
    publishable key; build the staging flavor.
13. **Seed AWS dev** for the smoke test (17.5): run the seed against the RDS database through a one-off ECS
    task or an SSM tunnel (never against prod).

Check: `curl https://api-dev.<domain>/health` → 200, and the staging app signs in and syncs.
Then set CloudWatch alarm emails (`-c alarmEmail=you@…`) and an AWS Budget alert.

Prod repeats steps 4–12 with `-c env=prod`, `api.<domain>`, the Clerk production instance, the Firebase prod
project, `AWS_DEPLOY_ROLE_ARN_PROD`, `AWS_RELEASE_ROLE_ARN`, `API_BASE_URL_PROD` and `CLERK_PUBLISHABLE_KEY_PROD`.

---

## 7. Real-phone checks (spec 17.4)

These need hardware, not accounts. Do them before the first release:
- Xiaomi/HyperOS phone: Autostart on, battery "No restrictions", app locked in Recents; capture still works after
  12 hours idle.
- Samsung phone: battery "Unrestricted"; capture works after a reboot.
- One real Maybank and one real Touch 'n Go payment of RM 1 are captured and parsed.
- Collect at least 5 real Grab and Google Wallet notifications (no personal data) into
  `apps/mobile/test/fixtures/` — their formats are assumed until then (Appendix C).
- Install the release APK over the previous release; data and tracking stay. Note the Play Protect wording for
  the tester guide.

---

## Reference: every GitHub secret and variable

| Name | Kind | Used by | Value |
|---|---|---|---|
| `ANDROID_KEYSTORE_BASE64` | secret | release-mobile | `base64` of the release keystore |
| `ANDROID_KEYSTORE_PASSWORD` | secret | release-mobile | keystore password |
| `ANDROID_KEY_ALIAS` | secret | release-mobile | `bolui` |
| `ANDROID_KEY_PASSWORD` | secret | release-mobile | key password |
| `CLERK_PUBLISHABLE_KEY_PROD` | secret | release-mobile | Clerk production `pk_live_…` |
| `API_BASE_URL_PROD` | variable | release-mobile | `https://api.<domain>` |
| `AWS_DEPLOY_ROLE_ARN_DEV` | variable (env dev) | deploy | role `bolui-dev-deploy-github` |
| `AWS_DEPLOY_ROLE_ARN_PROD` | variable (env prod) | deploy | role `bolui-prod-deploy-github` |
| `AWS_RELEASE_ROLE_ARN` | variable (env prod) | release-mobile | role `bolui-prod-release-github` |
| `AWS_DIFF_ROLE_ARN` | variable, optional | infra | read-only role for `cdk diff` comments |
| `CDK_DEV_CONTEXT_ARGS` | variable, optional | infra | `-c account=… -c domain=… -c certificateArn=…` |
