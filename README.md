# BoLui

![BoLui: every ringgit, one swipe. A payment card read from a Touch 'n Go notification, and a friend's post of a birthday omakase with its price.](docs/media/banner.png)

**Track without typing. Share without the awkwardness.**

BoLui is an Android money app for Malaysia. It records your spending from the payment notifications your bank and e-wallet apps already send, and lets you turn any payment into a post for your friends with the photo you already took. _Bô lui_ is Hokkien for "no money".

**[Watch the demo video (100 seconds)](docs/media/bolui-demo.mp4)** · [download the video](https://github.com/GrindingHZ/budgetForJapan/raw/main/docs/media/bolui-demo.mp4) · **[Download the app (APK)](https://github.com/GrindingHZ/budgetForJapan/releases/latest)**

|                   |                                                                                                                                                          |
| ----------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Who it is for** | Malaysian students who pay by QR and e-wallet all day and reach the 20th wondering where the allowance went.                                             |
| **Needs**         | Android 8.0 or later.                                                                                                                                    |
| **Install**       | Download the APK, pause Play Protect, install, then unlock notification access. [Step by step below](#install).                                          |
| **Sign-in**       | Your own email and a one-time code. There is no password and no test account is needed. Capture, checking payments and the plan work without signing in. |

## Who it is for

We built BoLui for the people closest to us: our own friends, most of them students. These are the problems we kept seeing, and what BoLui does about each one.

| What happens to our friends                                                                                                                                                                                                                        | What BoLui does about it                                                                                                                                |
| -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------- |
| The money comes in once (an allowance, a study loan payout, part-time pay) and goes out in dozens of small taps: say RM 8.50 for a drink, RM 17.60 for a ride, RM 32.80 for sushi. No single payment feels like spending, so the month ends early. | Every one of those payments is recorded when the bank or e-wallet notification arrives. The home screen shows what is left to spend this month.         |
| Budgeting apps and spreadsheets last until the first busy week of the semester, because every payment has to be typed in.                                                                                                                          | Nothing is typed. A payment is one swipe: right to keep it, left if it is not a payment.                                                                |
| Nobody talks about money, so you do not know whether you spend more than your housemates until you are broke.                                                                                                                                      | Housemates and lunch groups share a leaderboard where the lowest spending ranks first. Spending less becomes the thing to win.                          |
| They photograph their food every day and post almost none of it, because a food photo on its own is not much of a post.                                                                                                                            | Every payment can be a post: the photo they already took, with the shop and the price. That is the reason to post, and the reason friends open the app. |

It is not only students. 61 per cent of Malaysians do not have at least RM1,000 in savings for emergencies, according to a 2024 Bank Negara Malaysia report cited in The Vibes on 22 November 2026.

## The two things BoLui does

### 1. Your payments track themselves

<p>
  <img src="docs/media/app-home.png" width="250" alt="The BoLui home screen: RM 2,862.15 left to spend, the 50/30/20 plan, and a bar saying 3 payments are waiting to be checked" />
  <img src="docs/media/app-check.png" width="250" alt="A payment card read from a Touch 'n Go notification: RM 8.50 at Tealive, category Food suggested by AI, with Not a payment and Save buttons" />
</p>

1. You pay the way you always do. Your bank or e-wallet sends its usual notification.
2. BoLui reads it on your phone and puts the payment on a card: the amount, the shop and a suggested category.
3. You swipe right to keep it, or left if it is not a payment. Nothing counts in your totals until you do.

- It reads Maybank, Touch 'n Go, Grab and Google Wallet, plus any other app you tick that shows an amount in RM or MYR.
- It keeps working after the app is closed or the phone restarts.
- Duplicate alerts for one payment are merged, and giveaway or cashback alerts are filtered out.
- An AI reads each new kind of notification once. After three people have received the same wording, every phone reads it on its own with no AI call, so BoLui gets better with every user. [How the AI is used](#how-the-ai-is-used).

### 2. Every payment can be a post

<p>
  <img src="docs/media/app-feed.jpg" width="250" alt="The friends feed: a photo of a sushi platter with the caption Birthday omakase, the shop Sushi Hibiki, RM 380.00, and reactions from friends" />
  <img src="docs/media/app-leaderboard.png" width="250" alt="A group called Housemates SS15 with its code, a request to join, and a leaderboard where the lowest spending ranks first" />
</p>

1. Open a payment and tap **Share**.
2. Pick the photo you already took, add a caption and choose who sees it: your friends, one or more of your groups, or both.
3. Friends see the shop and the price, never your bank message. They react, and after 24 hours the post moves out of the feed into your archive.

- Add friends by username or QR code. Create or join a group with a group code.
- Each group has a monthly leaderboard where the lowest spending ranks first, overall and per category. You can hide single payments from it.
- Every friend who joins adds posts to your feed and a name to your leaderboard, so the app is worth more with each one.

## Also in the app

- **50/30/20 plan.** Your month against Needs, Wants and Savings: what is spent, what is left, and where you are heading. You can change the targets.
- **Category suggestions.** Your own usual choice first, then the AI's reading or what most people pick for that shop. Each one says where it came from.
- **Monthly summary.** On the 1st, a short summary of the month before. Every number comes from your own payments.
- **Cash.** Add a cash payment by hand.
- **Updates.** BoLui checks for a new version once a day and offers it itself.

## Install

BoLui needs Android 8.0 or later. It is not on the Play Store, and it asks to read notifications, so Android puts two locks in the way. Both take about a minute. The screenshots are from a Pixel on Android 16; other phones word things a little differently.

### Part 1: Install the APK

1. **Pause Play Protect.** In Malaysia, Google Play Protect refuses to install an app from a file when that app can read notifications. You see "App blocked to protect your device" with only an OK button. To get past it:
   1. Open the **Play Store** and tap your profile picture at the top right.
   2. Tap **Play Protect**, then the settings gear at the top right.
   3. Turn off **Scan apps with Play Protect**.
2. **Download.** On your phone, open the [latest release](https://github.com/GrindingHZ/budgetForJapan/releases/latest) and download `bolui-<version>.apk`.
3. **Open the file.** If Android says your browser or file manager is not allowed to install unknown apps, tap **Settings**, turn on **Allow from this source**, and go back.
4. **Tap Install.** If Play Protect offers "App scan recommended" instead of blocking, tap **Scan app**. It answers "This app looks safe", and you tap **Install**.
5. **Turn Play Protect back on.** Go back to the same switch and turn **Scan apps with Play Protect** on again.

<p>
  <img src="docs/media/install-scan.png" width="250" alt="Google Play Protect dialog: App scan recommended, with Scan app and Don't install app buttons" />
  <img src="docs/media/install-safe.png" width="250" alt="Google Play Protect dialog: This app looks safe, you can continue to install it, with an Install button" />
</p>

- **Samsung:** if the install is refused, turn off Auto Blocker for the install: Settings, **Security and privacy**, **Auto Blocker**. Turn it back on afterwards.
- **With a computer:** `adb install bolui-<version>.apk` over USB skips the Play Protect block.

### Part 2: Unlock notification access

On Android 13 or later, Android locks notification access for any app installed from a file. The order below matters: the menu in step 2 does not exist until Android has refused you once in step 1. BoLui walks you through the same three steps when you open it, and names your phone if it recognises the brand.

<p>
  <img src="docs/media/guide-1.png" width="250" alt="BoLui's own guide, step 1 of the lock: Let Android refuse once, with a drawing of the greyed-out switch" />
  <img src="docs/media/guide-2.png" width="250" alt="BoLui's own guide, step 2: Allow restricted settings, with a drawing of the App info page and its three-dot menu" />
  <img src="docs/media/guide-3.png" width="250" alt="BoLui's own guide, step 3: Turn on notification access, with a drawing of the switch turned on" />
</p>

1. **Let Android refuse once.** In BoLui, tap **Get started**, then **1. Open notification access**. Tap **BoLui** in the list, then tap the switch. It is greyed out, and Android shows "App was denied access" (older versions say "Restricted setting"). Close the message and go back to BoLui.
2. **Allow restricted settings.** Tap **2. Open App info**. Tap **⋮** at the top right, then **Allow restricted settings**, and confirm with your PIN or fingerprint. Go back to BoLui.
3. **Turn it on.** Tap **3. Open notification access**. Tap **BoLui** again. The switch works now: turn it on and tap **Allow**.

What the steps look like in Android's settings:

<p>
  <img src="docs/media/access-locked.png" width="200" alt="Step 1: the Allow notification access switch is greyed out and says Controlled by Restricted Setting" />
  <img src="docs/media/access-denied.png" width="200" alt="Step 1: Android's dialog App was denied access, with a Close button" />
  <img src="docs/media/access-allow.png" width="200" alt="Step 2: the App info page with the three-dot menu open, showing Allow restricted settings" />
  <img src="docs/media/access-unlocked.png" width="200" alt="Step 3: the Allow notification access switch is no longer greyed out" />
</p>

- **Xiaomi, Redmi and POCO:** the App info page is Xiaomi's own. "Allow restricted settings" is under **⋮** at the top right, or on some versions a row further down the page. If the phone shows a warning with a countdown when you turn access on, wait for it and tap OK.
- **No ⋮ menu, or no "Allow restricted settings" in it?** Step 1 was skipped. Do it again: the menu only appears after Android has shown its refusal.
- **Installed over USB with `adb`?** On most phones there is no lock, and BoLui shows a single "Turn on access" step instead.

### Part 3: Finish the setup

1. **Pick your payment apps.** Tick the bank and e-wallet apps BoLui should read.
2. **Keep it running.** Allow BoLui to run in the background when it asks. On Xiaomi phones also turn on Autostart.
3. **Sign in (optional).** Use your email and the one-time code BoLui sends. Signing in turns on sync, friends and groups, AI reading and the monthly summary.

More help, including what to do if capture stops: [tester guide](docs/runbooks/tester-guide.md).

## How the AI is used

**Reading notifications.** Hand-written rules read the common formats on the phone. When you are signed in, the text of each new payment notification also goes to BoLui's server for a second reading: is it a payment, how much, who is on the other side, and which category fits.

1. The phone replaces your own names with `[ME]` before sending.
2. The server first checks the wordings it has already learned. Only a wording nobody has sent before goes to the AI.
3. From the AI's answer the server keeps the pattern of the wording, with the amounts, numbers and the other side's name removed. It does not store or log the text itself.
4. Once three different people have received the same wording, the pattern is trusted and sent to every phone. From then on phones read that wording offline, with no AI call.
5. Saving a card or swiping it away counts as a vote. A pattern stops being used when at least three people disagree with it and they outnumber those who agree.

So the number of AI calls follows the number of new wordings, not the number of users or payments.

**Monthly summaries.** Rules work out the facts first. The AI only connects them and writes the words. Every number it writes is checked against the facts, and a plain template is used when the check fails.

**Providers.** The main provider is ILMU, from YTL AI Labs in Malaysia (`ilmu-glm-5.3-flash` for reading, `ilmu-glm-5.3` for summaries). When ILMU does not answer in time, Anthropic's Claude takes over (`claude-haiku-5-5` and `claude-opus-5-5`). Each request asks ILMU not to keep its content. With no AI key set, or when you are signed out or offline, cards come from the rules and the patterns already on the phone.

The decisions behind this are in [ADR 0024](docs/adr/0024-ai-reads-each-notification.md), [0025](docs/adr/0025-learned-notification-templates.md) and [0026](docs/adr/0026-ilmu-main-ai-provider.md).

## Privacy

- **Signed out**, none of your payments or notifications leave the phone. Capture, checking payments and the plan all work without an account.
- **Signed in**, BoLui asks for your agreement before the first upload. It then syncs the payments you save (including their notification text), your categories, your settings and the posts you share to your account.
- **Payments waiting to be checked** stay on the phone. The one exception is the AI reading above: the notification text is sent with your own names hidden, and is not stored.
- **Other people** see only your display name, your username, the posts you share with them, reactions and group leaderboard totals. Nobody else ever sees your notification text.
- **Deleting your account** removes your data from the server within 24 hours. Payments on the phone stay.

The full notice is in the app under Settings, Privacy notice.

## Run locally

You need Docker, Node 22+, [fvm](https://fvm.app), the Android SDK with an emulator, and JDK 17.

1. Clone the repository and copy the env file:
   ```bash
   git clone https://github.com/GrindingHZ/budgetForJapan.git && cd budgetForJapan
   cp .env.example .env
   ```
2. Put your keys in `.env`: `CLERK_SECRET_KEY` (sign-in), and optionally `ILMU_API_KEY` and `ANTHROPIC_API_KEY` for real AI. With both, ILMU is the main provider and Claude the fallback; either one also works alone. Put the Clerk publishable key in `apps/mobile/env/local.json`. See [external services](docs/runbooks/external-services.md) for where to get them.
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

More detail and troubleshooting: [local setup](docs/runbooks/local-setup.md).

## Project layout

| Path                    | What it holds                                                                                            |
| ----------------------- | -------------------------------------------------------------------------------------------------------- |
| `apps/mobile`           | The Android app: Flutter, with a local SQLite database (drift) so it works offline.                      |
| `services/api`          | The backend: NestJS and PostgreSQL. It runs on Render, with Supabase for the database and photo storage. |
| `packages/api-contract` | The OpenAPI contract and the test fixtures shared by the app and the API.                                |
| `docs`                  | [Decision records](docs/adr/README.md), [runbooks](docs/runbooks) and the spec.                          |

Contributing: [CONTRIBUTING.md](CONTRIBUTING.md).

## Credits

- Food photos in the screenshots and the video are from Wikimedia Commons: Meandkancil2020 (CC BY-SA 4.0), Sam Hidayat (CC BY-SA 4.0), Misaochan (CC BY 4.0), Battlesnake1 (CC0), Jo Hanshin (CC0), Joapplestwothree (CC BY-SA 4.0) and Luvpixy (CC BY-SA 4.0).
- The app screenshots and video footage were recorded on an Android emulator with demo accounts and made-up payments.
- The statistic is from a 2024 Bank Negara Malaysia report, as cited in The Vibes on 22 November 2026.
