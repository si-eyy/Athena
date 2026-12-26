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
flutter test                               # fake backend, no network
flutter run --dart-define-from-file=env/dev.json   # the app, on your Supabase
flutter run -t lib/widgetbook/main.dart    # component catalogue
```

### Android APK

```
flutter build apk --release --target-platform android-arm64 --dart-define-from-file=env/dev.json
```

The file is `build/app/outputs/flutter-apk/app-release.apk`: Android 7.0 or
later, 64-bit phones. It is signed with this PC's debug key, which is fine for
installing by hand but not for Google Play. An update only installs over the
old app when it is signed with the same key, so build it on the same PC.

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
  (Google / Apple buttons and the Terms line from the design are hidden
  until they work)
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
- [x] Balance and savings (`lib/core/engine/savings.dart`): Balance is what is
  left of the budget for its day, week or month (the newest budget picks
  which), and tapping it sets or changes the budget. Total Balance is the
  savings: what is left of a period's income joins it when the period ends,
  and overspending comes off at once. Nothing is stored, it follows from the
  dates; `DayWatcher` moves an open app to the new day
- [x] Wallet built to the Figma frames: Balance Details, To Pay (tick
  Paid to record the bill as a Bills & Utilities expense; tap the bill to
  edit, mark as paid or delete it), Savings Goals (tap to add savings or
  delete), Recent Transactions sorted by date (tap your own to edit or
  delete, with Undo). The Add sheet (Expenses / Income + budget),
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
  pill): greeting, suggestions, conversation, composer
- [x] Athena AI replies: Qwen3.5-0.8B on the phone answers from this
  month's totals; free, no daily limit, works offline, keeps a history
  and remembers facts about you and your partner (see
  "Athena AI chat" below)
- [x] Athena actions (`AthenaSprite`): she waves when the chat opens, then
  idles; thinks (dots, then a lightbulb) while an answer loads; talks when
  it arrives. Frames are
  `assets/athena/chat_<wave|idle|think|talk|worried|sad>_<n>.png`
  (8/8/6/4/6/6, 167 px with 2.0x and 3.0x); speed per action in
  `AthenaAction`
- [x] Athena's mood (`MoneyMood`): on Home and in the chat she is worried
  with less than 200 left (`kLowBalance`) or a budget that is 77% used, sad
  with nothing left or a budget that is over, and says so in a bubble on the
  balance card; reaching a savings goal makes her cheer
- [x] Daily calendar (`DayStrip`): swipe the days on Home, each with what was
  spent, and tap one to open it in Statistics. There the tab shows that day,
  or the week or month around it, with every transaction listed; the calendar
  button jumps further back and Today returns
- [x] Athena's tour (`lib/features/tour/`), from the Figma tutorial frames:
  it starts once, right after onboarding, and walks a new user through Home,
  Wallet, Statistics, adding a partner, Profile and Athena AI. The + buttons,
  the Profile tab and the chat button in it are the real ones. Skippable at
  any stop; "Take the Tour" in Profile starts it again. Her words and the
  order are in `tour_stops.dart`; a widget becomes a stop with
  `TourMark(TourSpot.x, child: ...)`
- [ ] Phase 6+ Profile to Figma, Realtime for money rows, reports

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
3. Then `supabase/migrations/20261211000000_profile_pictures.sql` → Run
   (only you and your partner can see your profile picture; photos only,
   2 MB at most).
4. Then `supabase/migrations/20261225000000_athena_memory.sql` → Run
   (Athena's chats and what she knows; each user sees only their own, not
   their partner's).
5. Paste `supabase/tests/rls_check.sql` → Run → expect `RLS check passed`.
6. Copy `env/dev.example.json` to `env/dev.json` and fill in the project URL
   and the **publishable** key (Project Settings → API Keys). Never the
   secret key: it bypasses Row Level Security. `env/dev.json` is
   git-ignored.

## Athena AI chat

Athena answers with Qwen3.5-0.8B (Apache-2.0) running on the phone itself,
through llama.cpp in the `llamadart` package. There is no AI server, key or
bill: chatting is free and works without internet.

Chats and the facts she is told are saved in Supabase, in the user's own
rows (`athena_chats`, `athena_messages`, `athena_memories`): the partner
cannot see them, but whoever manages the Supabase project can. The phone
keeps a copy of the open chat and the facts, and sends changes made offline
later.

- The chat opens where it was left. The clock button lists earlier chats.
- "Remember that my payday is the 15th", or a plain fact such as "I'm saving
  for a car", is kept and given to her with every question. Fixed patterns
  find the facts (`memory_finder.dart`), not the AI. The menu (⋮) → What
  Athena knows shows, changes and deletes them.
- Each user downloads the model once, from the chat: the note above the
  input box, or the menu (⋮) → Athena on this phone → Download. Sending a
  question before that opens the same sheet. The file is
  `unsloth/Qwen3.5-0.8B-GGUF/Qwen3.5-0.8B-Q4_K_M.gguf` from Hugging Face
  (533 MB), kept in the app's private cache and checked against its
  SHA-256 (`LlamaOfflineModel.sha256`); Remove frees it.
- What Athena sees: the open conversation, this month's totals (income,
  spending by category, budget used, savings, next bill, goals, and what each of you
  spent from the shared budget) and the facts she was told, never single
  transactions or their notes. The prompt is `LlamaOfflineModel.systemPrompt`.
- The model loads on the first question (a few seconds) and is freed 3
  minutes after the last answer (`LlamaOfflineModel.keepLoaded`). It needs
  about 1 GB of free memory.
- Android and iOS only; on the web Athena says she works in the phone
  app. iOS needs 16.4 or later (the deployment target is set to 16.4).
- Builds download llamadart's prebuilt llama.cpp runtime from GitHub
  (`leehack/llamadart-native`) the first time; only the llama.cpp runtime
  is bundled (`hooks: user_defines:` in `pubspec.yaml`).
- The earlier online version (Claude through a Supabase Edge Function,
  20 messages a day) is kept outside the project in
  `../../Archive/claude-online-chat/`.

