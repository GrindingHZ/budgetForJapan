# BoLui

BoLui is an Android money app for Malaysia. It keeps track of your spending from the payment notifications your bank and e-wallet apps already send, so you never have to type a payment in.

## Features

**Automatic payment capture**
BoLui reads payment notifications from the apps you choose: Maybank, Touch 'n Go, Grab and Google Wallet, plus any other app that shows an amount in RM or MYR. It keeps working in the background, even after the app is closed or the phone restarts. Duplicate alerts for the same payment are merged, and wallet top-ups are recognised as moving your own money.

**Check payments with a swipe**
Each new payment waits on a card. Swipe right to save it or left if it isn't a payment, with a few seconds to undo. Nothing counts in your totals until you confirm it. You can add cash payments by hand.

**Category suggestions**
BoLui learns from your own choices: once you usually put a shop in one category, it picks it for you. For shops you haven't seen, it suggests what most people choose, and for shops nobody has seen, an AI suggestion. The AI only ever suggests; it never picks for you.

**50/30/20 plan**
Each month compares your income with Needs (50%), Wants (30%) and Savings (20%). You see what you've spent, what's left, whether you're on track, and where you're heading by month end. You can change the targets and which bucket each category belongs to.

**Friends and groups**
Add friends by username or QR code, and create or join small groups with a group code. Share a payment with a photo and caption to your friends or groups, and react to theirs.

**Group leaderboard**
Each group has a monthly leaderboard where the lowest spending ranks first, overall and per category. You can hide single payments from it.

**Monthly insights**
On the first of each month you get a short summary of the month before: what changed, where most of your money went, recurring bills, and how you ranked in your groups. Every number comes from your own payments.

**Privacy**
Only payments you save leave the phone. Payments waiting to be checked stay on the device, and other people only see what you choose to share. You can delete your account at any time.

## Install

BoLui needs Android 8.0 or later.

1. Open the [latest release](https://github.com/GrindingHZ/budgetForJapan/releases/latest) on your phone and download `bolui-<version>.apk`.
2. Open the file. If Android asks, allow your browser or file manager to install unknown apps.
3. If Play Protect warns about the app, choose **Install anyway**. It warns because BoLui reads notifications and doesn't come from the Play Store.
4. Open BoLui and follow the setup: turn on notification access, tick your payment apps, and allow it to run in the background (on Xiaomi phones also turn on Autostart).
5. Sign in with Google or your email to sync, use friends and groups, and get AI suggestions. Capture, checking payments and the plan also work without an account.

BoLui checks for updates once a day and offers new versions itself.

## Run locally

You need Docker, Node 22+, [fvm](https://fvm.app), the Android SDK with an emulator, and JDK 17.

1. Clone the repository and copy the env file:
   ```bash
   git clone https://github.com/GrindingHZ/budgetForJapan.git && cd budgetForJapan
   cp .env.example .env
   ```
2. Put your keys in `.env`: `CLERK_SECRET_KEY` (sign-in), `ANTHROPIC_API_KEY` (optional, real AI) and `FCM_SERVICE_ACCOUNT_JSON` (optional, push). Put the Clerk publishable key in `apps/mobile/env/local.json`. See [external services](docs/runbooks/external-services.md) for where to get them.
3. Start the backend (Postgres, a local stand-in for photo storage, and the API on port 3000):
   ```bash
   make up
   ```
4. Install Flutter and start the emulator:
   ```bash
   cd apps/mobile && fvm install && cd ../..
   emulator -avd <your AVD> &
   ```
5. Run the app and give it notification access:
   ```bash
   make mobile-run
   make grant-listener
   ```
6. Sign in. Clerk test emails such as `you+clerk_test@example.com` accept the code `424242`.

More detail and troubleshooting: [local setup](docs/runbooks/local-setup.md). Contributing: [CONTRIBUTING.md](CONTRIBUTING.md).
