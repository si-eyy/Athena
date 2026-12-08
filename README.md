# Athena BT

Shared household budgeting app (Flutter + Riverpod + go_router + Supabase)
with Athena, a pixel-art guide. Build plan: `../Athena Full Build Roadmap.pdf`.

This project was assembled from the delivered zips, in this order:
engine phase 1a → design system batch 1 → batch 2 → components batch 3 →
phase 2 router. (`athena.zip` is an older September prototype and was
not merged; its Supabase schema is replaced by `supabase/migrations`.)

## Run

```
flutter pub get
flutter test                               # 163 tests (fake backend, no network)
flutter run --dart-define-from-file=env/dev.json   # the app, on your Supabase
flutter run -t lib/widgetbook/main.dart    # component catalogue
```

## Layout

| Path | What |
|---|---|
| `lib/core/engine/` | Pure-Dart money engine: integer minor units, budgets, stats, alerts, keypad |
| `lib/core/theme/` | Design tokens (`AthenaTokens`), colors, spacing, radius, type |
| `lib/core/athena/` | Mascot art enum, message templates, mood mapping |
| `lib/core/router/` | go_router config and the `AppSession` state that drives redirects |
| `lib/core/supabase/` | Supabase settings (from `env/dev.json`) and repository providers |
| `lib/features/auth/` | Phase 4: repository, validation, sign up / log in / verify / reset screens |
| `lib/features/` | Screens by feature; `transactions/` holds the money repository and controller |
| `lib/shared/widgets/` | Reusable components |
| `supabase/migrations/` | Phase 3 schema: households, shared/private rows, RLS, RPCs, realtime |
| `supabase/tests/rls_check.sql` | Paste into the SQL editor to prove private rows never leak |

## Status by roadmap phase

- [x] Phase 1 design system (light colors and DM Sans from the Figma file;
      bundled Roboto is the fallback for the ₱ sign, which DM Sans lacks)
- [x] Phase 2 architecture, router, four-tab shell
- [x] Phase 3 schema applied to the Supabase project
- [x] Phase 4 email auth: sign up, verify, log in, reset password
  (Google / Apple buttons from the design are not wired yet)
- [x] Phase 5 household: automatic solo household, Partner card and sheet
  on Profile (invite code, copy, join, new code, leave), live partner
  arrival via Realtime, "My spending / Our spending" toggle on Home.
  A household is capped at 2 people.
- [x] Splash and onboarding (8-step tour, name, currency) built to the
  Figma frames, with entrance, float and press animations that respect
  the system reduce-motion setting
- [x] Home built to the Figma frame (greeting with your name, balance
  card, income / expenses / balance, Savings, Payment Due, Monthly
  Spending chart, Recent Transactions with Expand). Figures come from
  the engine on the user's own rows
- [x] Wallet built to the Figma frames: Balance Details, To Pay (tick
  Paid to record the bill as a Bills & Utilities expense; long-press to
  delete), Savings Goals (tap to add savings or delete), Recent
  Transactions sorted by date. The Add sheet (Expenses / Income + budget),
  Add To Pay and Add New Goal sheets use the Figma keypad. Rows are read
  and written through `MoneyRepository` (Supabase), so Home, Wallet and
  Statistics show live data
- [x] Statistics built to the Figma frames: Daily / Weekly / Monthly tabs,
  spending by category against the period budget, one budget card per
  person (side by side in the shared view; tap the mode chip to switch),
  the combined snapshot and a status banner with Athena's nudge
- [x] Athena notices: every notification shows Athena's art for its kind
  (`AthenaNotice`); drop `assets/athena/avatar_<name>.png` to replace a
  stand-in
- [x] Athena AI chat screen (`/athena`, the sparkle button beside the nav
  pill): greeting, suggestions, conversation, composer. Replies come from
  `AthenaChatRepository`; until the AI server function exists Athena says
  she is not connected
- [x] Athena actions: drop frames named
  `assets/athena/chat_<idle|wave|talk|think>_<n>.png` and she plays them
  (`AthenaSprite`, 8 fps); until then still art with built-in motion
- [ ] Phase 6+ AI replies through a Supabase Edge Function, Profile to
  Figma, Realtime for money rows, reports

## Email templates (needed for Phase 4)

The app confirms accounts and resets passwords with a **code** typed into
the app, because a phone cannot open Supabase's email links without deep
links. Supabase's default emails only contain a link, so add the code:

Dashboard → Authentication → Emails → Templates:

- **Confirm signup**: add a line such as
  `<p>Your Athena code: <strong>{{ .Token }}</strong></p>`
- **Reset password**: the same line.

Keep the link too if you like: tapping it also confirms the account (the
browser then shows an error page, since there is no website yet), and the
user can log in in the app.

For quick testing you can instead turn **Confirm email** off
(Authentication → Sign In / Providers → Email): sign up then goes straight
to onboarding. Supabase's built-in mailer only sends a few emails per hour.

## Applying the schema

1. Supabase dashboard → SQL Editor → paste
   `supabase/migrations/20261204000000_initial_schema.sql` → Run.
2. Then `supabase/migrations/20261205000000_household_join_and_leave.sql`
   → Run (joining with your solo data, leaving).
3. Paste `supabase/tests/rls_check.sql` → Run → expect `RLS check passed`.
4. Copy `env/dev.example.json` to `env/dev.json` and fill in the project URL
   and the **publishable** key (Project Settings → API Keys). Never the
   secret key: it bypasses Row Level Security. `env/dev.json` is
   git-ignored.
