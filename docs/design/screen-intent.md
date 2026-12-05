# Screen intent

What each screen is for, the question the user brings to it every day, and the
one number or chart that answers it. References: the Coinbase iOS app on
Mobbin (home, asset detail, send, transactions, settings, notifications).

## Home: "Am I OK this month?"

- **Hero number, two chips to switch** (Coinbase's balance hero):
  - **Left to spend** (default when income is known): spendable allowance −
    spending. Allowance = income × (Needs % + Wants %), so the savings target is
    protected. Below it: "RM 42 a day for the next 28 days".
  - **Spent this month**: below it, the change against last month at the same
    day ("RM 378 more than this time last month").
  - With no income this month, Home falls back to last month's income and says
    so ("Based on November's income"). With no income at all it shows Spent only
    and offers "Add income to see what's left".
  - The chips get a tap hint (a hand taps the other chip) on the first three
    visits until one is tapped, then once more after 14 days without a tap.
    Still with reduced motion.
  - Considered: showing both at once. Rejected: two big numbers compete, and the
    chart can only answer one.
- **Chart: the one for the figure shown.** Left: one bar of spent against the
  limit, today's share of the month as a tick ("Today"). Spent: this month's
  running total against last month's for the same days (grey dashed), scrub
  to read a day. No periods, legend or limit line. Nothing spent yet: one muted
  line says so.
- **Plan** (one row): Needs, Wants and Savings as small rings, spent against
  target with the share inside, "spent / target" beneath. Tap opens Plan.
- **Waiting payments** live in the navigation island, not a banner.
- **Promo cards** (dismissible, illustrated): summary ready, invite friends.

## Plan: "Which bucket is off track, and by how much?"

- Hero: Left this month (income − spending), tap for Spent.
- One ring of the income: Needs, Wants, Uncategorised, Saved, the rest Left,
  with the Needs and Needs + Wants targets as marks; the income inside. It
  replaces the segmented bar: both said the same thing.
- Buckets: rows of spent, "of RM X target" and what is left (or the status) in
  its colour.
- Categories: ranked horizontal bars, largest first, one hue; a row opens
  Activity with that category's payments of the month.
- No projections ("At this pace") or month-on-month captions.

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
