# SmartKabari

SmartKabari is an Android Flutter app for transparent scrap pickups: published
reference prices, real weighed records, server-calculated totals, and a numbered
cash receipt. This repository contains the complete implementation of the
FOC/BSCS/F23-B semester project, currently at release `v1.2.0`.

- **Stack:** Flutter, Riverpod, go_router, Supabase (Postgres, Auth, Realtime).
- **Package:** `smartkabari`
- **Android application id:** `com.smartkabari.mobile`
- **Version:** `1.2.0+3` (versionName `1.2.0`, versionCode `3`)
- **Minimum Android SDK:** 24 (release APK targets SDK 36)

## Screenshots

Screenshots were captured from the installed `v1.0.0` release APK on an API 34
emulator against the live Supabase project, before the Phases 0–6 additions
(onboarding, notifications, saved addresses, support, settings, and the hidden
Admin Review console). All light/dark and state captures are in
[`docs/screenshots/`](docs/screenshots/).

| Screen | Light | Dark |
|---|---|---|
| Login | [01-login.png](docs/screenshots/01-login.png) | [01-login-dark.png](docs/screenshots/01-login-dark.png) |
| Customer home | [02-home-light.png](docs/screenshots/02-home-light.png) | [03-home-dark.png](docs/screenshots/03-home-dark.png) |
| Catalogue | [04-catalog-light.png](docs/screenshots/04-catalog-light.png) | [04-catalog-dark.png](docs/screenshots/04-catalog-dark.png) |
| Material detail | [05-material-detail-light.png](docs/screenshots/05-material-detail-light.png) | [05-material-detail-dark.png](docs/screenshots/05-material-detail-dark.png) |
| Estimate | [06-estimate-light.png](docs/screenshots/06-estimate-light.png) | [06-estimate-dark.png](docs/screenshots/06-estimate-dark.png) |
| Request pickup | [08-request-light.png](docs/screenshots/08-request-light.png) | [08-request-dark.png](docs/screenshots/08-request-dark.png) |
| Pickups | [10-pickups-light.png](docs/screenshots/10-pickups-light.png) | [10-pickups-dark.png](docs/screenshots/10-pickups-dark.png) |
| Booking detail | [11-booking-detail-light.png](docs/screenshots/11-booking-detail-light.png) | [11-booking-detail-dark.png](docs/screenshots/11-booking-detail-dark.png) |
| Customer profile | [12-profile-light.png](docs/screenshots/12-profile-light.png) | [12-profile-dark.png](docs/screenshots/12-profile-dark.png) |
| Collector open jobs | [13-collector-jobs-light.png](docs/screenshots/13-collector-jobs-light.png) | [13-collector-jobs-dark.png](docs/screenshots/13-collector-jobs-dark.png) |
| Collector job detail | [14-job-detail-light.png](docs/screenshots/14-job-detail-light.png) | [14-job-detail-dark.png](docs/screenshots/14-job-detail-dark.png) |
| Weigh accepted | [15-weigh-accepted-light.png](docs/screenshots/15-weigh-accepted-light.png) | [15-weigh-accepted-dark.png](docs/screenshots/15-weigh-accepted-dark.png) |
| Weigh input | [16-weigh-input-light.png](docs/screenshots/16-weigh-input-light.png) | [16-weigh-input-dark.png](docs/screenshots/16-weigh-input-dark.png) |
| Weigh recorded | [19-weighed-light.png](docs/screenshots/19-weighed-light.png) | [19-weighed-dark.png](docs/screenshots/19-weighed-dark.png) |
| Collector active jobs | [18-active-jobs-light.png](docs/screenshots/18-active-jobs-light.png) | [18-active-jobs-dark.png](docs/screenshots/18-active-jobs-dark.png) |
| Earnings | [20-earnings-light.png](docs/screenshots/20-earnings-light.png) | [20-earnings-dark.png](docs/screenshots/20-earnings-dark.png) |
| Receipt | [22-receipt-light.png](docs/screenshots/22-receipt-light.png) | [22-receipt-dark.png](docs/screenshots/22-receipt-dark.png) |

Additional evidence screenshots:

- 200% text scale: [request top](docs/screenshots/08-request-200-light.png),
  [request CTA](docs/screenshots/08-request-200-bottom-light.png),
  [weigh top](docs/screenshots/17-weigh-200-light.png),
  [weigh CTA](docs/screenshots/17-weigh-200-cta-light.png),
  [weigh dark](docs/screenshots/17-weigh-200-dark.png).
- Mapped login error (`invalid_credentials`):
  [24-login-error-light.png](docs/screenshots/24-login-error-light.png).
- TalkBack focus pass on home, booking detail, collector jobs, and weigh:
  [25-talkback-home-focus2.png](docs/screenshots/25-talkback-home-focus2.png),
  [25-talkback-detail-focus1.png](docs/screenshots/25-talkback-detail-focus1.png),
  [25-talkback-detail-focus2.png](docs/screenshots/25-talkback-detail-focus2.png),
  [26-talkback-jobs-focus.png](docs/screenshots/26-talkback-jobs-focus.png),
  [27-talkback-weigh-focus.png](docs/screenshots/27-talkback-weigh-focus.png).

## What is implemented

The complete two-role pickup loop is implemented and live-verified:

- **Auth and routing:** email/password sign-in and sign-up with email
  confirmation kept on. The app is link-first because new Supabase Free
  projects using the built-in mailer send the default link-only templates
  (`{{ .ConfirmationURL }}`): the user opens the confirmation link on the same
  phone (`smartkabari://auth-callback`), which signs them in, or the recovery
  link, which opens the set-new-password screen even on a cold start. The
  check-inbox screens offer "Resend email" with a 60 s cooldown, and an "I've
  opened the link" re-check. Optional 6-digit code entry (`{{ .Token }}`)
  stays behind the `AUTH_EMAIL_OTP` build flag for projects with custom SMTP
  and edited templates. Also: pending Kabariwala approval gate with
  pull/resume/Realtime auto-detect, suspended state with status reason,
  role-aware `go_router` redirects, flattened customer/collector tab shells,
  and `state.extra` handoff from catalogue to estimate/request.
- **Hidden Admin Review console:** visible only to users in the SQL-seeded
  `public.admin_users` allowlist (server-checked via `is_admin()`); approve,
  reject, suspend and reactivate Kabariwalas with a mandatory 3–300 character
  reason, row locks, blocked self-actions, and an append-only audit log. All
  reads/writes use admin-only `SECURITY DEFINER` RPCs; ordinary customers and
  collectors never see the entry or can call the RPCs.
- **Customer:** home with live reference rates and active pickup stream,
  catalogue search/filter, material detail with next-step guidance, estimate,
  request pickup with validation, prefilled items and saved-address reuse,
  pickups history with search, booking detail with live realtime status
  updates, cancel, confirm, and an itemized receipt that can be copied/shared
  as text.
- **Collector:** open jobs with area filters, local sort (soonest, heaviest,
  highest value, area) and a NEW badge for arrivals while the app was in the
  background, no customer PII before accept, job detail with atomic accept and
  next-step guidance, active jobs, start trip, weigh form prefilled from
  estimates with an estimated-weight warning, step progress semantics and
  server-returned final total, earnings with today/week/month/all totals,
  period segments, slip search, day grouping and receipt links, and profile
  with collector summary.
- **Onboarding and settings:** first-run welcome, role-specific walkthroughs
  (customer/collector), theme choice (system/light/dark) and alert preferences
  saved locally on the device. Push notifications are not enabled in v1; the
  switches only store local preferences.
- **Activity center:** in-app notification feed grouped into Today, Yesterday
  and Earlier, unread badge on the bell, mark one/all read, and taps that jump
  to the related pickup, receipt, or collector active jobs. Notifications are
  written by database triggers (booking events, account approval/suspension)
  and stream live through Realtime; clients only read their own rows and flip
  `read_at` through RPCs.
- **Saved addresses:** customers add, edit and delete labelled pickup
  addresses (owner-only RLS, RPC-only writes) and reuse them in the request
  form. Labels are capped at 40 characters.
- **Help, support and account deletion:** in-app Help & FAQ, legal pages, a
  support request form with history, and a request/cancel account-deletion
  workflow. Support tickets are handled through the `admin_list_support_requests`
  and `admin_update_support_request` RPCs (no admin UI for tickets yet).
- **Resilience:** connectivity bus shows an offline banner as a live region,
  flips root data providers on reconnect, and offers manual retry; writes are
  never queued offline.
- **Shared:** profile edit, cancellation, role shells, error mapping to the
  master §4.4 messages, loading/empty/error states, non-retryable error states
  without a retry button, and post-action cache invalidation with
  `.autoDispose` feature controllers.
- **Design and accessibility:** Kraft Ledger light/dark tokens, paper grain,
  weigh-slip cards, stamp chips, 48 dp targets, visible labels, semantics
  labels for fields/dropdowns and progress steps, live-region offline banner,
  and 200% text-scale checks on the main flows.
- **Server-authoritative money:** all writes go through `SECURITY DEFINER` RPCs;
  the client never computes stored totals or writes business tables directly.

## Repository layout

```text
lib/core/            theme, widgets, router, errors, formatting, DI, config,
                     connectivity, platform helpers
lib/domain/          enums, models, inputs, repository contracts
lib/data/supabase/   the only Supabase-aware implementations
lib/data/local/      device-local settings storage
lib/features/        auth, admin, onboarding, home, catalog, estimate,
                     request, pickups, booking, addresses, collector,
                     notifications, profile, settings, support, shell, gallery
supabase/            migrations 0001-0016, seed, and security audit
test/                unit tests, widget tests, and hand-written fakes
docs/                master spec, Part A/B/C work packages, screenshots
```

## Setup

1. Install Flutter stable and the Android toolchain.
2. Copy `config/dev.example.json` to git-ignored `config/dev.json` and fill in
   the Supabase project URL and publishable key. Never commit that file.
3. Apply the database objects in filename order:
   `supabase/migrations/0001_*.sql` through
   `0013_platform_enablers.sql`, then `supabase/seed.sql`. Use
   `supabase db push` or the Supabase SQL editor. Migration `0013` adds saved
   addresses, the notification feed and triggers, support requests, the
   account-deletion workflow, and Realtime for notifications.
4. Configure Supabase Auth (Dashboard → Authentication):
   - Keep email confirmation enabled.
   - Set the **Site URL** to a real URL (not `localhost:3000`) and add
     `smartkabari://auth-callback` to **Redirect URLs**. Both confirmation and
     recovery links return through this custom scheme.
   - Default (free-plan) mode: leave the built-in confirmation and recovery
     templates unchanged; they include the link the app handles. Free-plan
     notes: projects created on/after 2026-06-03 cannot edit auth email
     templates while using the built-in mailer, and the built-in mailer only
     delivers to project team addresses (max 2 emails/hour). To deliver mail
     to real users, configure **custom SMTP** (Authentication → SMTP; free on
     the Free plan, raises the limit to 30 emails/hour) or a Send Email hook;
     either also unlocks the templates.
   - Optional code mode: after adding `{{ .Token }}` to both templates, enable
     the in-app 6-digit code fields with
     `--dart-define=AUTH_EMAIL_OTP=true` (or add `"AUTH_EMAIL_OTP": true` to
     `config/dev.json`). Without the flag, the app uses the link-first flow
     and shows no code fields.
5. Run the app:

```bash
flutter pub get
flutter run --dart-define-from-file=config/dev.json
```

`.env` is only for CLI or direct database access and is git-ignored; the app
itself reads only `SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY` from
`config/dev.json`.

Create accounts through the app. New accounts verify their email by opening
the confirmation link on the phone (or with the 6-digit code when
`AUTH_EMAIL_OTP=true`), and collector accounts start `pending` until approved.
To grant the hidden Admin Review console to an operator, seed the allowlist
manually in SQL (there is no client write path):

```sql
insert into public.admin_users (user_id, note)
select id, 'Owner admin'
from auth.users
where email = '<your-account-email>'
on conflict (user_id) do nothing;
```

That operator signs in and opens **Profile → Admin review**; customers and
collectors never see the entry, and the admin RPCs reject non-admin callers.

## Live demo project

The Supabase project is deployed and migrated through `0016`: `0001`–`0013`
cover the core schema, `admin_users`, review metadata, the `admin_audit_log`,
saved addresses, notifications, support requests and the account-deletion
workflow; `0014` adds profile pictures and the private `avatars` bucket;
`0015` widens the catalogue to 78 active materials across 10 categories;
`0016` widens the area limit to 2–64 characters. The expanded seed and the
10-check `supabase/tests/security_audit.sql` were applied/run on the live
project by the operator on 23 December 2026 (operator-reported; output not
archived in the repository). The owner account is seeded in the `admin_users`
allowlist for live review-console use.

Demo accounts exist in the live project (emails only; passwords are never
committed to Git):

- `demo.customer@example.com`
- `demo.other@example.com`
- `demo.collector@example.com` (approved and active)

Email confirmation is enabled on the live project. New sign-ups see a
check-inbox screen that guides them to open the confirmation link on the same
phone, with a resend-email cooldown and an "I've opened the link" re-check;
password reset sends a recovery link that opens the set-new-password screen
(including on a cold start). The collector pending screen shows a verified
banner plus approval status that refreshes on pull, app resume and Realtime
profile updates. The three demo accounts above are already confirmed.

**Free-plan behavior and dashboard follow-up:** the app defaults to the
link-first flow because the live project's built-in Supabase mailer sends the
default link-only templates (`{{ .Token }}` templates are locked on the Free
plan until custom SMTP or a Send Email hook is configured; the built-in mailer
also only reaches project team addresses, max 2 emails/hour). **Dashboard
follow-up still required for real outside users:** add
`smartkabari://auth-callback` to Redirect URLs, set the Site URL away from
`localhost:3000`, and configure custom SMTP (or a Send Email hook) so
confirmation/recovery emails reach non-team addresses. After updating both
templates to include `{{ .Token }}`, the optional 6-digit code mode can be
enabled with `--dart-define=AUTH_EMAIL_OTP=true`. Until those dashboard steps
are done, only link-based delivery to team addresses is usable.

## Verification

Run locally:

```bash
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
```

Current verified result (2026-12-21, `v1.1.0+2`): `dart format` clean,
`flutter analyze` reports no issues, and **288 tests pass** across 36 test
files. Coverage includes the original booking flow plus Phase 0–6 additions:
link-first auth screens, resend-email cooldown, recovery cold-start PKCE
signal, OTP-flag mode, pending auto-detect, admin
guard/RPC UI and hidden-route checks, welcome and role walkthroughs, onboarding
gates, settings persistence and load/save failure fallbacks, offline banner
live region and reconnect refetch, notification grouping/bell/unread/mark-read
and role-aware navigation, saved addresses CRUD and the 40-character label
cap, support form/deletion request/cancel, material detail retry gating,
receipt clipboard copy, collector job sorting and NEW badge, weigh
estimated-weight guidance and step semantics, earnings summary cards/period
filters/search/day grouping/receipt links, profile appearance/alerts
persistence, link tiles, collector stats/deletion badge, and 200% text-scale
checks on the main screens.

Current verified result (2026-12-23, `v1.2.0+3`): `dart format` clean,
`flutter analyze` reports no issues, and **332 tests pass** across 43 test
files, including the Kraft Ledger 2.0 redesign, profile avatars, the expanded
catalogue and the area picker.

The live database security audit (`supabase/tests/security_audit.sql`) passes
all nine checks:

1. RLS is enabled on every public table.
2. No non-SELECT table grants exist for `anon`/`authenticated`.
3. No `anon` function execution grants exist.
4. No RLS-enabled table is missing a policy.
5. `material_current_prices` keeps `security_invoker=true`.
6. The seed reports 8 active and 8 priced materials.
7. Every price is inside the allowed range.
8. Every Phase 1–5 RPC is `SECURITY DEFINER` with a fixed `search_path` and no
   `anon` execute grant.
9. Saved addresses, notifications and support requests have RLS enabled.

Live verification against the deployed project after applying `0013`
(2026-12-21):

- **Security audit:** 9/9 checks pass.
- **Migration checks:** `0013` tables, constraints, triggers, RLS and the
  owner-only grants are present; `realtime.send` exists and `notifications` is
  in the `supabase_realtime` publication.
- **RPC smoke suite:** 31/31 checks pass, covering saved-address
  create/edit/delete/ownership, notification generation on booking and account
  events, mark-read/mark-all-read (including cross-user denial), support
  request validation/ownership, account-deletion request/cancel, and
  admin-only access on the support RPCs.
- **End-to-end matrix:** 51/51 checks pass (auth, catalogue, profile,
  booking, isolation, accept/start/weigh/confirm state machine, server
  totals, receipts, earnings, cancellation, denied direct writes).
- **Race test:** two collectors accepting one booking — one succeeds, the
  other gets `BOOKING_ALREADY_TAKEN`, exactly one stored collector.

Phase 0 live admin-review authorization probes (`probe_admin.js`,
2026-12-21) pass **32/32** checks:

- Unauthenticated callers get 401 for admin RPCs and admin tables.
- Customer/collector tokens get `is_admin() = false`, `FORBIDDEN` from
  `admin_list_collectors`, `admin_list_audit` and
  `admin_review_collector`, empty results from RLS-protected admin tables,
  and 403 on direct `profiles`/`admin_users`/`admin_audit_log` writes.
- Simulated admin transactions verify self-approval block (`FORBIDDEN`),
  invalid action/reason/state/non-collector errors, suspend/reactivate state
  changes, one audit row per decision, and rollback leaves live data untouched.
- `profiles` is present in the `supabase_realtime` publication for pending
  screen auto-detect; all four functions are `SECURITY DEFINER` with
  `search_path=''`, no `anon` execute grant.

Live API evidence from the earlier integration pass (re-run on 2026-12-21;
still passing):

- **End-to-end matrix:** 51/51 checks passed, covering demo sign-in and roles,
  catalogue/prices, profile updates and phone validation, booking creation,
  cross-user booking/transaction isolation, open-job PII-free projection,
  atomic accept and duplicate accept (`BOOKING_ALREADY_TAKEN`), start, wrong
  item set/negative/over-max weights (`INVALID_QUANTITY`), duplicate
  start/submit/confirm/cancel (`INVALID_STATE`), server total `4920`, exactly
  one transaction, receipt embedding, earnings, cancellation, and denied direct
  table writes.
- **Race test:** two collectors accepting one booking produced HTTP 204 for the
  winner and HTTP 400 `BOOKING_ALREADY_TAKEN` for the loser, with exactly one
  stored collector.
- **§4.4 error mapping:** every master §4.4 code maps to its specified message
  in unit tests, including structured PostgREST `23505` and `PGRST301` codes,
  network/timeout, unknown, auth `invalid_credentials`, and
  `user_already_exists`. The wrong-password login path was also exercised on
  the release APK and showed "Email or password is incorrect." without
  replacing the form.

A7 integration pass on the installed release APK (API 34 emulator):

- Light/dark screenshots for every screen and key state.
- Live two-role loop through the UI: customer request, collector accept/start/
  weigh (newspaper 1.0 kg, cardboard 0 kg → estimate Rs 26, server final total
  Rs 30), customer confirm, and receipt `SKR-261221-0005`; the database stored
  `final_total_paisa = 3000` and one transaction.
- Realtime check: with customer booking detail open, the booking was accepted
  through the live API and the UI flipped to `ACCEPTED` without manual refresh.
- 200% text scale checks on request and weigh: primary CTAs stayed reachable.
- TalkBack pass on home, booking detail, collector jobs, and weigh; shared
  field/dropdown semantics are also covered by widget tests.
- Probe bookings/transactions were removed after verification, restoring the
  demo database baseline (3 bookings, 2 transactions).

## Release build

### Release signing

Release builds use your own upload key when `android/key.properties` exists
(git-ignored). Copy `android/key.properties.example`, generate a key once, and
back it up somewhere safe - losing the key means you cannot update the app on
Google Play:

```bash
keytool -genkeypair -v -keystore android/app/upload-keystore.jks ^
  -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

Then fill in `storePassword`, `keyPassword`, `keyAlias` and
`storeFile=app/upload-keystore.jks` in `android/key.properties`. `*.jks`,
`*.keystore` and `android/key.properties` are git-ignored and must never be
committed. When `android/key.properties` is absent, release builds fall back to
the debug signing key so local release testing still works. For Google Play,
also build an app bundle with `flutter build appbundle --release
--dart-define-from-file=config/dev.json`.

### Build and verify

```bash
flutter clean
flutter pub get
flutter analyze
flutter test
flutter build apk --release --dart-define-from-file=config/dev.json
```

Verified `v1.2.0+3` release artifact (2026-12-23, built locally on Windows
without an Android device or emulator), published as `SmartKabari-v1.2.0.apk`
on the GitHub `v1.2.0` release:

- Path: `build/app/outputs/flutter-apk/app-release.apk`
- Size: 60,876,202 bytes (58.1 MB)
- SHA-256: `41EADAACB50109674274FEC2A12A6135E0B572279C0B6B13B369E065E6704F7B`
- Signer: `CN=SmartKabari, OU=Mobile, O=SmartKabari, L=Islamabad, C=PK`
  (release key from the local git-ignored `android/key.properties`; certificate
  SHA-256 `48b93f7ddf8b574cee04b6a7ffe5d0c7d06dfa2ac36c9e6e6df97d7035eaac97`)
- Package: `com.smartkabari.mobile`, versionCode `3`, versionName `1.2.0`
- minSdk `24`, targetSdk `36`, launchable activity
  `com.smartkabari.smartkabari.MainActivity`
- Manifest permission: `android.permission.INTERNET`, plus the
  `smartkabari://auth-callback` deep-link intent filter.
- Contents: Kraft Ledger 2.0 redesign, profile pictures, 78-material /
  10-category catalogue, 271-area picker (migrations `0014`–`0016`).
- Not installed on a device/emulator during this pass; the manual on-device
  checklist is in the project report §12.11.

Earlier `v1.1.0+2` release artifact (2026-12-21, built locally on Windows
without an Android device or emulator):

- Path: `build/app/outputs/flutter-apk/app-release.apk`
- Size: 57,795,679 bytes (55.1 MB)
- SHA-256: `E3E0F62F98A758BF5AF01FA871DBA6DFED164880296F53A1D4202FF20B56A65A`
- Signer: `CN=SmartKabari, OU=Mobile, O=SmartKabari, L=Islamabad, C=PK`
  (release key from the local git-ignored `android/key.properties`; certificate
  SHA-256 `48b93f7ddf8b574cee04b6a7ffe5d0c7d06dfa2ac36c9e6e6df97d7035eaac97`)
- Package: `com.smartkabari.mobile`, versionCode `2`, versionName `1.1.0`
- minSdk `24`, targetSdk `36`, launchable activity
  `com.smartkabari.smartkabari.MainActivity`
- Manifest permission: `android.permission.INTERNET`, plus the
  `smartkabari://auth-callback` deep-link intent filter.
- Branded legacy + adaptive launcher icon (Kraft Ledger moss/paper "SK" slip).
- Debug-only `/dev/gallery` is guarded by `kDebugMode`, so it is not reachable
  in the release build; `AUTH_EMAIL_OTP` defaults to false (link-first auth).
- Not installed on a device/emulator during this pass (only Windows tooling
  was available), so the on-device screenshot/TalkBack/200% pass for the new
  screens is still a follow-up.

Earlier `v1.0.0` release artifact (2026-12-21, tagged, installed and verified
on an API 34 x86_64 emulator): 55,777,067 bytes, SHA-256
`CDD87777ECE4247A41803447F695AEB8AE131D266D59FF0240F7C6C0AD95083B`,
versionCode `1`, versionName `1.0.0`, attached to the GitHub `v1.0.0` release.

## Known limitations and deviations

- **Icons:** `phosphor_flutter` 2.1.0 no longer compiles on Flutter 3.50 because
  `IconData` is final. The UI uses Material vector icons with matching semantic
  names; this is a recorded deviation from master §8.3.
- **Seed prices:** `supabase/seed.sql` follows Part A Step 7 exactly
  (glass 200, hard plastic 3500, e-waste 15000 paisa/kg). Master §6.12 lists
  different glass/hard-plastic prices and copper instead of e-waste; Part A's
  owner checklist is treated as authoritative for the seed.
- **Email confirmation on the Free plan:** enabled on the live project. The
  app defaults to the link-first flow because the built-in mailer sends locked
  link-only templates and only delivers to team addresses (max 2/hour).
  Dashboard Redirect URL/Site URL configuration and custom SMTP (or a Send
  Email hook) are still required before outside users receive mail; once both
  templates include `{{ .Token }}`, build with
  `--dart-define=AUTH_EMAIL_OTP=true` to enable the in-app 6-digit code
  fields.
- **Collector approval and admin tooling:** there is still no admin role in
  `profiles`. Approvals and suspension happen through the hidden Admin Review
  console, visible only to the SQL-seeded `admin_users` allowlist. Support
  tickets and deletion requests have admin RPCs but no admin screen yet.
- **Offline writes:** writes are never queued offline; the app shows the mapped
  retryable error and keeps loaded read data visible, per master §8.9.
- **Notifications:** the in-app feed is live through Realtime; push
  notifications are not enabled in v1, so the alert switches in Profile only
  store local preferences.
- **Deferred optional extras:** weigh proof photos, ratings and phone-number
  OTP were optional in Phase 5 and are not implemented. Urdu/RTL localisation
  was optional and is deferred.
- **Device-level verification gap:** the Phase 0–6 additions and the Kraft
  Ledger 2.0 redesign (release `v1.2.0+3`) were verified via unit/widget tests,
  `flutter analyze`, the signed release build, and live Supabase scripts plus
  the operator-applied migrations and audit. No Android emulator or physical
  device was available this pass, so new-screen screenshots, TalkBack
  walkthroughs, avatar upload, area picker and 200% text-scale checks on a
  device are unverified beyond the widget tests; the manual checklist is in the
  project report §12.11.
- **Scope:** CO₂/impact screens, maps, SMS/email providers, and paid services
  are out of scope for v1.

## Team and course

- Sajidullah Khan (4995-FOC/BSCS/F23-B) - foundation, database, auth, routing,
  booking detail/confirm, integration, release.
- Muhammad Nouman Rana (4968) - customer catalogue, estimate, request, pickups,
  receipt, profile.
- Hasnain Ahmed (4980) - collector jobs, accept/start, weigh, earnings, profile.

Course: BS Computer Science, FOC/BSCS/F23-B, 7th Semester.
