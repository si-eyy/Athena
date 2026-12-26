<p align="center">
  <img src="docs/readme/hero.webp" alt="Athena BT: one budget for two people. Three phones show Statistics, Home and the Athena AI chat." width="100%">
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Flutter-3.41-4A67A8?logo=flutter&logoColor=white" alt="Flutter 3.41">
  <img src="https://img.shields.io/badge/Dart-3.11-5383A8?logo=dart&logoColor=white" alt="Dart 3.11">
  <img src="https://img.shields.io/badge/Supabase-Postgres%20%2B%20RLS-3F8570?logo=supabase&logoColor=white" alt="Supabase with Row Level Security">
  <img src="https://img.shields.io/badge/iPhone-16.4%2B-1D3557?logo=apple&logoColor=white" alt="iPhone, iOS 16.4 or later">
  <img src="https://img.shields.io/badge/Android-7.0%2B-1D3557?logo=android&logoColor=white" alt="Android 7.0 or later">
</p>

<p align="center">
  <a href="#meet-athena">Meet Athena</a> ·
  <a href="#a-look-inside">A look inside</a> ·
  <a href="#how-it-works">How it works</a> ·
  <a href="#get-started">Get started</a> ·
  <a href="#roadmap">Roadmap</a>
</p>

**Athena BT is a budgeting app for you and your partner.** Track what you
spend, plan what's left, and choose entry by entry what the two of you share.
A small pixel-art guide named Athena keeps an eye on the numbers, and her face
tells you how the month is going before you read a single one.

## Meet Athena

<table>
  <tr>
    <td align="center" width="25%"><img src="docs/readme/athena-wave.webp" width="150" alt="Athena waving"><br><b>Says hello</b><br><sub>when you open the chat</sub></td>
    <td align="center" width="25%"><img src="docs/readme/athena-think.webp" width="150" alt="Athena thinking"><br><b>Thinks it over</b><br><sub>while she works on an answer</sub></td>
    <td align="center" width="25%"><img src="docs/readme/athena-worried.webp" width="150" alt="Athena worried"><br><b>Gets worried</b><br><sub>when money or budget runs low</sub></td>
    <td align="center" width="25%"><img src="docs/readme/athena-sad.webp" width="150" alt="Athena sad"><br><b>Feels it too</b><br><sub>when there is nothing left</sub></td>
  </tr>
</table>

You can also ask her things. Her AI runs **on the phone itself**: after one
533 MB download, chatting
is free, has no daily limit and works without internet.

## A look inside

<table>
  <tr>
    <td align="center" width="33%"><img src="docs/readme/home.webp" width="250" alt="Home screen with total balance, income, expenses and a daily calendar"></td>
    <td align="center" width="33%"><img src="docs/readme/add.webp" width="250" alt="Adding an expense with the calculator keypad"></td>
    <td align="center" width="33%"><img src="docs/readme/statistics.webp" width="250" alt="Monthly statistics with a spending chart by category"></td>
  </tr>
  <tr>
    <td align="center" valign="top"><b>Home</b><br><sub>What you saved, what came in, what went out and what's left of the budget. Tap a day to see where it went.</sub></td>
    <td align="center" valign="top"><b>Quick add</b><br><sub>A keypad that does the sums for you, and one tick to share the entry with your partner.</sub></td>
    <td align="center" valign="top"><b>Statistics</b><br><sub>By day, week or month, by category and by person, measured against your budget.</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/readme/wallet.webp" width="250" alt="Wallet with bills to pay and savings goals"></td>
    <td align="center"><img src="docs/readme/partner.webp" width="250" alt="Partner sheet showing the two people in the household"></td>
    <td align="center"><img src="docs/readme/chat.webp" width="250" alt="Chat with Athena about this month's spending"></td>
  </tr>
  <tr>
    <td align="center" valign="top"><b>Wallet</b><br><sub>Bills with due dates, savings goals and every transaction. Deleted something by mistake? Undo it.</sub></td>
    <td align="center" valign="top"><b>Partner</b><br><sub>Pair up with an invite code. What they share shows up on your phone live.</sub></td>
    <td align="center" valign="top"><b>Athena AI</b><br><sub>Ask about this month, or tell her something to remember.</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/readme/offline.webp" width="250" alt="Home while offline, with two changes waiting to sync"></td>
    <td align="center"><img src="docs/readme/tour.webp" width="250" alt="Athena explaining the total balance during the tour"></td>
    <td align="center"><img src="docs/readme/profile.webp" width="250" alt="Profile with name, password and preferences"></td>
  </tr>
  <tr>
    <td align="center" valign="top"><b>Works offline</b><br><sub>Keep adding without a signal. Changes wait on the phone and sync once you're back.</sub></td>
    <td align="center" valign="top"><b>Guided tour</b><br><sub>Athena walks new users through every screen. Skip it, or take it again any time.</sub></td>
    <td align="center" valign="top"><b>Profile</b><br><sub>Your name, your photo, your password and dark mode.</sub></td>
  </tr>
</table>

### After dark

<p align="center">
  <img src="docs/readme/dark-home.webp" width="250" alt="Home in dark mode">
  <img src="docs/readme/dark-statistics.webp" width="250" alt="Statistics in dark mode">
  <img src="docs/readme/dark-chat.webp" width="250" alt="Athena AI chat in dark mode">
</p>

<sub>These are the app's real screens, drawn with made-up sample data for "Mia"
and "Leo" and placed in a phone frame. The chat is a written example; Athena's
own answers will differ.</sub>

## How it works

```mermaid
flowchart LR
  subgraph phone["Your phone"]
    app["Athena BT<br/>Flutter app"]
    copy[("Kept copy and<br/>waiting changes")]
    ai["Athena AI<br/>Qwen3.5-0.8B"]
    app <--> copy
    app <--> ai
  end
  subgraph supabase["Supabase"]
    rules{{"Row Level Security"}}
    db[("Postgres")]
    rules --- db
  end
  partner["Your partner's phone"]
  app <-->|"your entries"| rules
  rules <-->|"shared entries, live"| partner
```

- **Private unless you share it.** The database, not only the app, hides your
  private entries and your chats with Athena from your partner. **Share with
  partner** starts ticked when you add from "Our spending", so untick it to
  keep an entry to yourself.
- **Money is never a decimal guess.** Amounts are whole centavos in a
  pure-Dart engine with its own tests.
- **The AI stays on the phone.** Your questions are not sent to an AI company.
  Chats and remembered facts are saved in your own Supabase rows.

Good to know: the invite code keeps working after a partner leaves, so tap
**Make a new code** when that happens.

## Built with

| Part | Made with |
|---|---|
| App | Flutter, Riverpod, go_router, fl_chart |
| Backend | Supabase: Auth, Postgres, Realtime, Storage |
| On-phone AI | Qwen3.5-0.8B through llama.cpp (`llamadart`) |
| Design | Figma, DM Sans, a hand-tuned light and dark theme |

## Get started

You need Flutter 3.41 and a free Supabase project.

```
git clone https://github.com/si-eyy/Athena.git
cd Athena
flutter pub get
```

1. Set up the database: see [Supabase setup](#supabase-setup).
2. Copy `env/dev.example.json` to `env/dev.json` and fill in your project URL
   and **publishable** key. Never the secret key.
3. Run it:

```
flutter run --dart-define-from-file=env/dev.json   # the app, on your Supabase
flutter test                                       # fake backend, no network
flutter run -t lib/widgetbook/main.dart            # component catalogue
```

### Android APK

```
flutter build apk --release --target-platform android-arm64 --dart-define-from-file=env/dev.json
```

The file is `build/app/outputs/flutter-apk/app-release.apk`: Android 7.0 or
later, 64-bit phones. It is signed with the building PC's debug key, which is fine for
installing by hand but not for Google Play. An update only installs over the
old app when it is signed with the same key, so build it on the same PC.

### iPhone

An iPhone app can only be built on a Mac, so GitHub does it: add the
`SUPABASE_URL` and `SUPABASE_ANON_KEY` (publishable key) secrets, then run
**Actions → iPhone build**. The finished run has an `Athena.ipa` to install
with Sideloadly and a free Apple ID.

## Roadmap

- [x] Design system, light and dark
- [x] Accounts by email: sign up, verify, log in, reset
- [x] Households of two, with live updates
- [x] Home, Wallet, Statistics and Profile
- [x] Athena: moods, guided tour and on-phone AI chat
- [x] Offline mode
- [ ] Notifications: bill reminders and budget alerts
- [ ] Exports and email reports
- [ ] End-to-end test on real phones

## For developers

### Supabase setup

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

<details>
<summary><b>Email templates</b>: sign-up and reset codes</summary>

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

</details>

<details>
<summary><b>Project layout</b></summary>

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

</details>

<details>
<summary><b>What is built, in detail</b></summary>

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
- [x] One look for every notification (`AthenaNotification`): Athena beside a
  bubble with 16 px margins, a close button and a swipe down to put it away,
  10 px over the bottom bar. Show a message with `showAthenaSnack`; the
  Statistics notice and "Your budget didn't load" use the same widget
- [x] Offline mode: Home, Wallet and Statistics open without internet, and
  what you add there waits on the phone and syncs once (see "Without
  internet")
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
- [x] Profile to Figma, profile photos, and live updates for money rows
- [ ] Phase 7 notifications, Phase 8 exports and email reports, Phase 10
  end-to-end test

</details>

<details>
<summary><b>Without internet</b>: how offline mode syncs</summary>

The phone keeps the server's last money rows, your profile and your household
(`PhoneNotes`, the phone's own storage; no extra package). Every change to the
money goes the same way, online or not:

1. It is written on the phone (`money.waiting.<user>`), then sent. The screen
   shows the last rows with the waiting changes done on top
   (`OfflineMoneyRepository`).
2. If there is no answer within 3 seconds it is marked "Waiting to sync". The
   app tries again every 15 seconds while it is open, when it comes back to
   the front, and when someone taps the strip under the header. It does not
   sync while the app is closed.
3. Each new row gets its id on the phone, so one that is sent twice is still
   one row. Nothing had to change in Supabase.

- What the server turns down (a bill your partner paid meanwhile, a row that
  was deleted) is dropped, and Athena says so.
- Signing out removes the kept figures, profile and household from the phone.
  Changes that still wait stay, and are sent when that person logs in there
  again. Another account on the same phone never sees or sends them.
- Still needs internet: the first log in on a phone, signing up, joining or
  leaving a partner, and changing your name, picture, dark mode or currency.
- Figures on the phone are as private as the phone itself: they are not
  encrypted by the app.

</details>

<details>
<summary><b>Athena AI chat</b>: the model, memory and privacy</summary>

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

</details>
