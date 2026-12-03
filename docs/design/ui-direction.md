# BoLui – UI direction (v1)

The spec leaves visual design open (section 1.4, Appendix F: "P1–P7 may use plain Material widgets").
This document fixes a small, consistent look so every screen feels like one app. It is **presentation only**:
nothing here changes domain rules, data, sync or API behaviour. All of it lives in
`apps/mobile/lib/core/theme/` and `features/*/presentation/`.

## Name

**BoLui** — Malaysian Hokkien slang *bô lui*, "no money". The app is the friend who makes sure you are never bo lui at month end. Tagline: "Every ringgit, one swipe." The pocket icon stays: an empty pocket.
Application ids: `my.bolui.app` (prod), `my.bolui.app.dev`.

## Principles

1. **Money first.** The amount is the biggest thing on every card and row. Tabular figures.
2. **One main action per screen**, in the accent colour (Save payment, Save all, Share, Post).
3. **Calm, not gamified.** Leaderboards and insights use the same quiet style; no confetti, no emoji in UI chrome.
4. **Honest AI.** Anything AI-written or AI-suggested carries a small "Suggested" / "Written by AI" label.
5. **Thumb reach.** Primary actions sit at the bottom; Check payments is swipe + two big buttons.

## Tokens (Material 3, `ColorScheme.fromSeed` overridden with these)

| Token | Light | Dark | Use |
|---|---|---|---|
| primary (pandan) | `#0E7C66` | `#5ED3B5` | App bar accents, selected tab, links |
| accent (kopi gold) | `#F2A93B` | `#F5BC5E` | The one main action button (FilledButton) |
| onAccent | `#2A1D05` | `#2A1D05` | Text on accent |
| background | `#F7F6F2` | `#11161C` | Scaffold |
| surface | `#FFFFFF` | `#1A2129` | Cards, sheets |
| surfaceVariant | `#EFEDE6` | `#242C36` | Chips, inputs |
| ink | `#15191E` | `#ECEFF3` | Body text |
| muted | `#5D6670` | `#9BA6B2` | Secondary text |
| spent | ink | ink | Spent amounts are plain ink, shown as `RM 12.50` |
| received | `#13804B` | `#6FD3A0` | `+ RM 12.50` |
| danger | `#C8372A` | `#FF7B6B` | "over", errors, Not a payment |
| warn | `#A85A00` | `#F0B060` | "close to limit" |
| needs | `#2F6FDE` | `#6FA0FF` | Needs bucket |
| wants | `#E0663A` | `#FF9A72` | Wants bucket |
| savings | `#2BA36B` | `#6FD3A0` | Savings bucket |

Category colours follow Koban's ringgit-note scheme and are stored per category (`colorHex`):
food `#E5483B`, transport `#1F6FE0`, shopping `#7B4FD6`, bills `#E07A0F`, health `#0E9C95`,
entertainment `#6E9A12`, groceries `#2E9E5B`, housing `#8D6E63`, transfer_out `#546E7A`,
savings `#2BA36B`, other `#6B7686`; received: salary `#13804B`, side_income `#00897B`, gift_in `#AD1457`,
refund `#5C6BC0`, repayment `#7CB342`, other_income `#78909C`. Uncategorized `#9E9E9E`.

## Type

System font (Roboto) — no bundled fonts. Scale: display amount 34/40 w800; title 20/28 w700;
body 15/22 w400; label 13/18 w600; caption 12/16 w500. Amounts use `FontFeature.tabularFigures()`.

## Shape and spacing

8-pt grid. Cards radius 20, chips and buttons radius 14 (stadium for chips), sheets radius 24 top.
Elevation 0 with a 1-px `outlineVariant` border; only the swipe card has a soft shadow.

## Navigation

Bottom `NavigationBar` with 5 destinations: **Home**, **Activity**, **Plan**, **Social** (Feed / Friends / Groups
as top tabs), **Me** (profile, Insights, Settings). Check payments opens full-screen over the shell.
Settings is grouped: Payments (payment apps, my accounts, categories; a "Tracking stopped – Fix" row only when
capture is broken), Account and privacy (account, notifications, privacy notice), About (about, licences).
Sync status, the notification log, Troubleshooting and Check for updates live in Developer options, shown after
tapping the version in About 7 times.
Non-prod builds show a thin banner at the top: `DEV · 10.0.2.2:3000` (TR-NET-11).

## Key screens

- **Home**: tracking status pill (green "Tracking payments" / red "Tracking stopped – Fix"), a big
  "N payments to check" card in accent when N > 0, this month's 50/30/20 card (three horizontal bars
  Needs/Wants/Savings with status words), latest 5 payments.
- **Check payments**: one card stack. Card shows source app, time, amount (display size), Spent/Received toggle,
  shop, category row (picked category as a filled chip with a source caption: "You usually pick" /
  "Most people pick"; up to 3 option chips; "Suggested" chip has a small sparkle outline; More…).
  Bottom: `Not a payment` (outlined, danger) and `Save payment` (accent). Save all appears as a top action
  when allowed. Undo snack bar for 6 s.
- **Plan**: month switcher, income headline, three bucket tiles with progress bars and status words
  ("on track", "close to limit", "over by RM 200"), uncategorized line with Categorise, pace line.
- **Feed**: post cards — author row, amount + shop + category chip, optional photo (4:3), caption,
  reaction bar (like, wow, same, ouch, smart as text-labelled pills with counts).
- **Group**: header with code (copy + QR), members, leaderboard with month picker and horizontally
  scrolling tabs (Total, Food, …); rank number, name, total; unranked members greyed at the bottom.
- **Insights**: month list; one month shows the AI summary in a tinted card labelled
  "Summary written by AI from the facts below.", then each fact as a row.

## Copy

English only, all strings in ARB (`lib/core/l10n/app_en.arb`). Use the glossary words from spec 1.5:
Payment, Shop, Check payments, Saved, Own transfer, Bucket, Needs/Wants/Savings, Group, Post.
