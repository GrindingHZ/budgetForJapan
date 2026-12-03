# Screen intent

What each screen is for, the question the user brings to it every day, and the
one number or chart that answers it. References: the Coinbase iOS app on
Mobbin (home, asset detail, send, transactions, settings, notifications).

## Home: "Am I OK this month?"

- **Hero number, tap to switch** (Coinbase's balance hero):
  - **Left to spend** (default when income is known): spendable allowance −
    spending. Allowance = income × (Needs % + Wants %), so the savings target is
    protected. Below it: "RM 42 a day for the next 28 days".
  - **Spent this month**: below it, the change against last month at the same
    day ("RM 378 more than this time last month").
  - With no income this month, Home falls back to last month's income and says
    so ("Based on November's income"). With no income at all it shows Spent only
    and offers "Add income to see what's left".
  - Considered: showing both at once. Rejected: two big numbers compete, and the
    chart can only answer one.
- **Chart: pace, not a lone rising line.** This month's running total (primary
  line) against last month's running total for the same days (grey dashed, the
  emphasis form), with the allowance as a dashed horizontal line when known. A
  cumulative line always rises; the comparison is what makes it informative.
  Ranges 1W and 1M compare; 3M, 1Y and All show the trend alone.
- **Rows under the hero** (Coinbase's Crypto / Cash rows): Needs, Wants and
  Savings as a meter list (name, bar against target, amount).
- **Waiting payments** live in the navigation island, not a banner.
- **Promo cards** (dismissible, illustrated): summary ready, invite friends.

## Plan: "Which bucket is off track, and by how much?"

- Hero: Left this month (income − spending), tap for Spent.
- One tall segmented bar of the income: Needs, Wants, Saved, Left, with the
  50/30/20 targets as ticks. Read at a glance, no donut.
- Buckets: meter list with the target marker and a status pill ("Over by
  RM 120", "RM 80 left").
- Categories: ranked horizontal bars, largest first, one hue, with the change
  against last month as a coloured arrow percentage (Coinbase stats rows).
- "At this pace: RM X by month end" stays, next to the Spent figure.

## Activity: "What did I spend on? Where is that payment?"

- Month summary: Spent and Received, plus a daily column chart for the month
  (today emphasised; tap a day to jump to it).
- Day headers carry the day's total.

## Insights: "How did this month compare?"

- List: six-month spending columns, the selected month emphasised; each row
  gives the month's total and the change against the month before.
- Month: facts as a stats list (label and context on the left, value on the
  right, coloured arrow percentages).

## Payment detail: "Is this right, and is it normal?"

- Coinbase transaction detail: big amount, then rows.
- Context row: "3rd payment at Tealive this month · RM 29.40 in total".

## Check payments

- Fast by design. Saving is reversible, so no success screen (Coinbase keeps
  those for irreversible money movement): a toast with Undo, then the next card.
- All caught up and empty states are illustrated.

## Add payment

- Number pad first (Coinbase send). After saving: back with a toast, not a
  success screen, for the same reason as Check payments.

## Leaderboard: "Where do I rank, and how far is the next person?"

- Ranked horizontal bars, me highlighted and everyone else grey; the gap to the
  person above.

## Me and Settings

- Coinbase profile and settings: plain rows under bold section titles, Sign out
  as text at the end, version underneath.

## Navigation island

- A floating black capsule (Apple's Dynamic Island) with icon-only tabs. When
  payments are waiting it grows a live status on the left ("4 to check"), and
  tapping that opens Check payments.
