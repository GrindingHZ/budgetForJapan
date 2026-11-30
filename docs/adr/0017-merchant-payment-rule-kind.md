# 0017. "Paid … to" notifications are merchant payments

- Status: Accepted
- Date: 2026-11-30

## Context

BR-KEY-02 classes a counterparty by the exact rule's kind first, then by business words and
personal-name markers. The Touch 'n Go `tng_paid_to` rule ("You have paid RM6.90 to ZUS COFFEE.")
and the Maybank `maybank_payment_of` / `maybank_m2u_paid` rules had no kind, so a shop such as
"ZUS COFFEE" (no Appendix A business word) was classed `unknown` and never reached the crowd
directory. E2E-02 (kev.new gets "Most people pick" for ZUS COFFEE) could not pass.

These texts are QR / wallet merchant payments. A DuitNow QR can, however, pay a person's own
wallet (the original brief's food stall on a personal TnG), so calling them plain `business`
would send a person's name to the crowd directory and AI, which BR-KEY-03 forbids.

## Decision

Add the rule kind `merchantPayment` for the three "paid … to" / "payment of … to" rules.
It classes the counterparty as `business`, unless the name has a personal-name marker
(BIN, BINTI, A/L, …), in which case it is `person`. The user's own override still wins.
The seed's TypeScript port of the rules follows the same rule.

## Consequences

- E2E-02 works: ZUS COFFEE paid through TnG is a business and gets the crowd pick.
- A person paid by QR whose name has no marker (for example "AH SENG") is classed `business`
  and its cleaned name can reach the crowd directory and AI. The user can mark it
  "This is a person". Accepted for v1.
