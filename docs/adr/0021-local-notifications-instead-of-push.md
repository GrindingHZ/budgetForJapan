# 0021. Local notifications instead of push

- Status: Accepted
- Date: 2 Dec 2026
- Deciders: product owner

## Context

Spec 7.5 sends friend, group, post, reaction and insight alerts through Firebase Cloud Messaging. That needs
two Firebase projects, a service account on the server and Google Services config in the app. The owner
prefers not to depend on Firebase.

## Decision

- The API stores each alert in a per-user inbox (`user_notifications`), still honouring each user's
  notification toggles and the reaction throttle, and serves it at `GET /v1/me/notifications`.
- After every sync (app start and resume, after saves, and the 15-minute background task) the app fetches
  new inbox items and shows them as local notifications. Taps open the same screens as before.
- Firebase, push tokens and the devices endpoints are removed. Inbox rows are deleted after 30 days.

## Consequences

- Alerts arrive at the next sync, typically within 15 minutes when the app is in the background, instead
  of instantly. Android can delay background work further on battery saver.
- No Firebase setup, keys or `google-services.json` files.
