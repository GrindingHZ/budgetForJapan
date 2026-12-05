# BoLui – design system (v2)

BoLui looks and behaves like a polished native money app in the style of the Coinbase app, in
BoLui green and with BoLui's own mark. Tokens and component anatomy follow the Coinbase Design
System (CDS, Apache-2.0, see [NOTICE.md](NOTICE.md)); everything is re-implemented natively in
Flutter. Presentation only: nothing here changes domain rules, data, sync or API behaviour.

- Tokens: `apps/mobile/lib/core/theme/` (`tokens.dart` exports everything).
- Components: `apps/mobile/lib/core/widgets/ui/` (`ui.dart` barrel).
- Gallery: Settings → Developer options → **Design system** (`/settings/developer/design`),
  every component with a light/dark switch.

## Name and brand

**BoLui** — Malaysian Hokkien slang *bô lui*, "no money". Tagline: "Every ringgit, one swipe."
The mark is a lowercase "b" whose bowl is an empty coin (*bô lui*, no money), in
`docs/design/brand/bolui_mark.svg`, painted by `BoLuiMark` from the same path data. The wordmark is "BoLui" in Inter Display Bold
(`BoLuiLogo`). Launch: solid primary green, centred white mark, white wordmark at the bottom
(Android splash and `BoLuiLaunchScreen`, the first Flutter frame).
Application ids: `my.bolui.app` (prod), `my.bolui.app.dev` (slate launcher icon).

## Rules

1. **One primary action per screen**: a `PrimaryButton` (filled green pill, 56 tall). Everything
   else is `SecondaryButton` (grey pill), `TertiaryButton` (green text) or a list row.
2. **Flow screens** (sign-in, add, settings forms): close X (or back arrow) top left, optional
   grey pill action top right, big bold title, muted body, fields with labels above, the primary
   pill pinned at the bottom (`FlowScaffold`).
3. **Lists are `ListCell`s**: 40-px icon circle, title + description, value at the end, chevron
   when it opens something. Group them under a `SectionHeader` (bold 20, green "View all").
4. **Money**: Inter with tabular figures (`AppText.money`, `amountLarge`, `amountHero`). The
   amount is the biggest thing in its card. Spent = `fg`, received = `fgPositive` with "+".
5. **Icons**: Phosphor (`phosphor_flutter`), regular weight; fill weight for selected states.
   No Material icons in new UI.
6. **Real illustrations only**: never draw logos or pictures from stacked shapes. Empty, error,
   success and onboarding states and promo cards use the CDS illustrations recoloured green
   (`Illustration`, `EmptyState.illustration`, `PromoCard.illustration`); small spots fall back to an
   icon in a tinted circle.
7. **Flat**: no shadows; surfaces separate by colour (`bgAlternate`) or a hairline (`line`).
8. **Calm and honest**: no confetti, and no emoji in chrome except the reaction pills (👍 😮 🙋 😬 💡); no "·" separators in plan and status lines, which use layout instead; AI output carries a "Suggested" /
   "Written by AI" `StatusPill`.
9. **Navigation is an island**: a floating dark capsule with icon-only tabs that grows a live
   status ("2 payments to check") like Apple's Dynamic Island. See `screen-intent.md` for what
   each screen is for.
10. Light is the primary look; the app follows the system theme (`ThemeMode.system`).

## Colour

Spectrum: CDS hue ramps 0…100 (`LightSpectrum.green60`, `DarkSpectrum.gray15`, …) for green,
gray, red, yellow, orange, indigo, teal. Read roles with `context.colors` (`BoLuiColors`).

| Role | Light | Dark | Use |
|---|---|---|---|
| bg | `#FFFFFF` gray0 | `#0A0B0D` gray0 | Screens |
| bgAlternate | `#EEF0F3` gray10 | `#141519` gray5 | Filled cards, icon circles, search pill |
| bgSecondary | `#EEF0F3` gray10 | `#282B31` gray15 | Secondary buttons, resend pill |
| bgElevated | `#FFFFFF` | `#1E2025` gray10 | Sheets, dialogs, menus |
| bgInverse | `#0A0B0D` | `#FFFFFF` | Selected segmented tab, toasts |
| bgPrimary | `#098551` green60 | `#0B8552` green40 | Primary button |
| bgPrimaryPressed | `#047043` green70 | `#067044` green30 | Pressed primary |
| bgPrimaryDisabled | `#83E0BA` green15 | `#025230` green15 | Disabled primary (white label) |
| bgPrimaryWash | `#E6F3EE` | `#163027` | Selected chip, nav circle, promo icon |
| fg | `#0A0B0D` | `#FFFFFF` | Text |
| fgMuted | `#5B616E` gray60 | `#8A919E` gray60 | Secondary text |
| fgPrimary | `#047043` green70 | `#44C28D` green70 | Links, selected icons |
| fgPositive | `#098551` green60 | `#27AD75` green60 | Received, up |
| fgNegative | `#CF202F` red60 | `#F0616D` red60 | Errors, over budget, down |
| fgWarning | `#884C00` yellow70 | `#DEBD17` yellow60 | Close to limit (amber) |
| bgWarning | `#EBBA00` yellow40 | `#E5CD30` yellow70 | Amber fills |
| line / lineHeavy | gray60 at 20 % / 66 % | gray60 at 20 % / 66 % | Hairlines / input borders |
| needs / wants / savings | `#425BE9` / `#E1591B` / `#007BB3` | `#798AF5` / `#F07836` / `#00AADF` | Buckets |

Contrast (WCAG 2.1, AA = 4.5 for text):

| Pair | Light | Dark |
|---|---|---|
| White on bgPrimary (button label) | 4.68 | 4.68 |
| White on bgPrimaryPressed | 6.17 | 6.16 |
| fg on bg | 19.69 | 19.69 |
| fgMuted on bg | 6.21 | 6.21 |
| fgMuted on bgAlternate | 5.44 | 5.76 |
| fgPrimary on bg | 6.17 | 8.76 |
| fgPrimary on bgPrimaryWash | 5.41 | 6.29 |
| fgPositive on bg | 4.68 | 6.86 |
| fgNegative on bg | 5.38 | 6.22 |
| fgWarning on bg | 6.82 | 10.69 |
| fg on bgWarning | 10.83 | — |
| White on bgPrimaryDisabled | 1.57 (disabled, exempt) | — |

Category colours stay per category (`colorHex`, ADR 0022); show them with `IconCircle.category`.

## Type

Inter (400/500/600/700) and Inter Display (600/700), bundled in `assets/fonts` (SIL OFL).
CDS scale (`AppText`), size/line-height/weight:

| Style | Spec | TextTheme |
|---|---|---|
| display1 / 2 / 3 | 64/72, 48/56, 40/48 · 600 Display | displayLarge / Medium / Small |
| title1 | 28/36 · 700 Display | headlineLarge (flow titles) |
| title2 | 28/36 · 600 Display | headlineMedium |
| title3 | 20/28 · 600 | headlineSmall, titleLarge (section headers) |
| title4 | 20/28 · 400 | — |
| headline | 16/24 · 600 | titleMedium (buttons, cell titles) |
| body | 16/24 · 400 | bodyLarge, bodyMedium |
| label1 / label2 | 14/20 · 600 / 400 | labelLarge, titleSmall / — |
| caption / legal | 13/16 · 500 / 400 | labelMedium / bodySmall, labelSmall |
| amountHero | 80/88 · 600 Display, tabular | keypad amount |
| amountLarge | 32/40 · 700 Display, tabular | balances |

## Space, shape, motion

- Space (`AppSpace`): 2, 4, 6, 8, 12, 16, 24, 32, 40, 48, 56, 64, 80; screen gutter 20.
- Radius (`AppRadius`): 4, 8, 12 (inputs), 16 (cards), 24 (promo cards, sheets, dialogs), pill.
- Sizes (`AppSize`): controls 56 (compact 40), media 40, icons 16/24/32, borders 1, focus 2.
- Elevation (`AppElevation`): none; menus only `raised`.
- Motion (`AppMotion`): fast 100–150 ms, moderate 200–300 ms, slow 350–1000 ms; curves
  `global`, `enterFunctional`, `exitFunctional`, `enterExpressive`, `exitExpressive` (CDS).

## Components (`core/widgets/ui`)

| Component | Anatomy |
|---|---|
| `BoLuiMark`, `BoLuiLogo`, `BoLuiLaunchScreen` | Brand mark, lockup, launch frame |
| `AppTopBar`, `TopBarPill` | Back arrow / close X, optional centred title, grey pill action |
| `FlowScaffold`, `FlowHeader` | Flow screen: title1 + muted body, fields, bottom pill |
| `PrimaryButton`, `SecondaryButton`, `TertiaryButton`, `ButtonPair` | Pills, 56 tall, spinner when loading, tinted when disabled |
| `AppTextField` | Label above (label1), 56-tall field, radius 12, 1-px border, 2-px green focus, helper/error |
| `CodeInput`, `ResendCodePill` | 6 boxes over one hidden field (paste, SMS autofill); "Resend code in 19" |
| `ListCell` (`.navigation`, `.toggle`, `.destructive`) | Media, title/description, value/detail, chevron or switch |
| `SectionHeader` | title3 + green action link |
| `AppCard`, `PromoCard` | Outlined or filled card (16); dismissible promo on bgAlternate (24) |
| `SegmentedTabs` | Pill tabs, black selected pill |
| `PeriodChips` | 1W 1M 3M 1Y, selected = green-wash pill |
| `BigAmount`, `NumberPad` | "5 RM" huge number + muted currency + blinking cursor; 4×3 keypad using `AmountInput` rules |
| `AmountHeader`, `CircleIconButton` | Label, 32-px balance, coloured delta; grey round button |
| `LineChart`, `Sparkline` | Smooth monotone line, dotted fading area fill, drag to scrub |
| `DonutRing`, `SplitDonut` | Progress ring (closes red over its max) with a centre; a whole split around a ring with target marks |
| `TapHint` | One-off hand tapping a control, ripple per press; still with reduced motion |
| `AppStepper`, `MetaLine` | Check / numbered steps with connector; green clock "Approx. 2 min" |
| `EmptyState`, `IconCircle` | Icon in tinted circle, title, body, action |
| `StatusPill`, `NotificationBadge` | Tone pills; red count badge |
| `AppNavigationBar` | Icons only; selected = filled green icon on wash circle |
| `TopSearchBar`, `TopBarIcon` | Grey search pill + icon actions with badge |
| `showAppBottomSheet`, `showToast` | Sheet with title (radius 24); inverse floating toast |
| `Skeleton`, `SkeletonListCell` | Grey blocks with a slow opacity pulse |

Material widgets still in feature code pick up the same look from `AppTheme` (pill buttons,
outlined inputs, flat app bars, sheets, dialogs, snack bars, chips, switches, checkboxes).
The v1 names (`BoLuiSpace`, `BoLuiType`, `BoLuiColors.ink/muted/accent/…`) remain as deprecated
aliases mapped to the new tokens; new code uses `AppSpace`, `AppText` and the CDS roles.

## Navigation

Bottom navigation with 5 destinations: **Home**, **Activity**, **Plan**, **Social** (Feed /
Friends / Groups as top tabs), **Me** (Insights, Settings). Check payments opens full screen over
the shell. Non-prod builds show a thin banner at the top: `DEV · 10.0.2.2:3000` (TR-NET-11).

## Copy

English only, all strings in ARB (`lib/core/l10n/app_en.arb`); the gallery's sample content is
developer-only. Glossary words from spec 1.5: Payment, Shop, Check payments, Saved, Own transfer,
Bucket, Needs/Wants/Savings, Group, Post.
