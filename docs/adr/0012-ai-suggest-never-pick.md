# 0012. AI suggests categories and never picks them

- Status: Accepted
- Date: 30 Nov 2026
- Deciders: product owner, mobile lead, backend lead

## Context

Claude Haiku can guess a category for a shop that has no personal or crowd history. A wrong automatic pick quietly corrupts the 50/30/20 plan. For insights, a model writing numbers can make some up.

## Decision

- **Category guess**: the backend calls Claude Haiku (`AI_GUESS_MODEL=claude-haiku-5-5`) with only the cleaned shop name and direction. The result is shown **as an option chip only, never auto-selected**. Results are cached (`ai_category_cache`, 30 days).
- **Insights**: rule-based facts are built first (F01–F11). The model (`AI_INSIGHT_MODEL=claude-opus-5-5`) only connects the facts and writes the words. Every number it writes is checked against the facts, and on a failure a template is used instead.
- `AI_PROVIDER=fake` locally and in CI. Only the `ai` module imports the Anthropic SDK.

## Consequences

- The user stays in control of every saved category.
- Insights can be fact-checked automatically. The cost is an extra validation step and a template fallback.
- There are no per-user AI limits during the hackathon. Caching, Haiku for guesses and the Batch API for insights keep costs down.
