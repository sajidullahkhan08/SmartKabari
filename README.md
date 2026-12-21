# SmartKabari

SmartKabari is an Android Flutter app for transparent scrap pickups: published
reference prices, real weighed records, server-calculated totals, and a numbered
cash receipt. This repository contains the completed `v1.0.0` implementation of
the FOC/BSCS/F23-B semester project.

- **Stack:** Flutter, Riverpod, go_router, Supabase (Postgres, Auth, Realtime).
- **Package:** `smartkabari`
- **Android application id:** `com.smartkabari.mobile`
- **Version:** `1.0.0+1` (versionName `1.0.0`, versionCode `1`)
- **Minimum Android SDK:** 24 (release APK targets SDK 36)

## Screenshots

Screenshots were captured from the installed release APK on an API 34 emulator
against the live Supabase project. All light/dark and state captures are in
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

- **Auth and routing:** email/password sign-in and sign-up, pending collector
  approval gate, suspended state, role-aware `go_router` redirects, flattened
  customer/collector tab shells, and `state.extra` handoff from catalogue to
  estimate/request.
- **Customer:** home with live reference rates and active pickup stream,
  catalogue search/filter, material detail, estimate, request pickup with
  validation and prefilled items, pickups history, booking detail with live
  realtime status updates, cancel, confirm, and receipt.
- **Collector:** open jobs with area filters and no customer PII before accept,
  job detail with atomic accept, active jobs, start trip, weigh form prefilled
  from estimates, server-returned final total, earnings, and profile.
- **Shared:** profile edit, cancellation, role shells, error mapping to the
  master §4.4 messages, loading/empty/error states, and post-action cache
  invalidation with `.autoDispose` feature controllers.
- **Design and accessibility:** Kraft Ledger light/dark tokens, paper grain,
  weigh-slip cards, stamp chips, 48 dp targets, visible labels, semantics
  labels for fields/dropdowns, 200% text-scale checks, and TalkBack focus pass.
- **Server-authoritative money:** all writes go through `SECURITY DEFINER` RPCs;
  the client never computes stored totals or writes business tables directly.

## Repository layout

```text
lib/core/            theme, widgets, router, errors, formatting, DI, config
lib/domain/          enums, models, inputs, repository contracts
lib/data/supabase/   the only Supabase-aware implementations
lib/features/        auth, home, catalog, estimate, request, pickups,
                     booking, collector, profile, shell, gallery
supabase/            migrations 0001-0011, seed, and security audit
test/                unit tests, widget tests, and hand-written fakes
docs/                master spec, Part A/B/C work packages, screenshots
```

## Setup

1. Install Flutter stable and the Android toolchain.
2. Copy `config/dev.example.json` to git-ignored `config/dev.json` and fill in
   the Supabase project URL and publishable key. Never commit that file.
3. Apply the database objects in filename order:
   `supabase/migrations/0001_*.sql` through `0011_fix_list_open_jobs.sql`, then
   `supabase/seed.sql`. Use `supabase db push` or the Supabase SQL editor.
4. Run the app:

```bash
flutter pub get
flutter run --dart-define-from-file=config/dev.json
```

`.env` is only for CLI or direct database access and is git-ignored; the app
itself reads only `SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY` from
`config/dev.json`.

Create accounts through the app. Collector accounts start `pending`; approve
one in SQL with:

```sql
update public.profiles
set account_status = 'active'
where id = '<collector-uuid>' and role = 'collector';
```

## Live demo project

The Supabase project is deployed and migrated through `0011`; the seed produced
8 active materials, all with current prices (newspaper 3000, cardboard 2200,
PET 6000, hard plastic 3500, aluminium 32000, iron/steel 9000, glass 200,
e-waste 15000 paisa/kg).

Demo accounts exist in the live project (emails only; passwords are never
committed to Git):

- `demo.customer@example.com`
- `demo.other@example.com`
- `demo.collector@example.com` (approved and active)

Email confirmation is enabled on the live project, so new sign-ups must confirm
their email before they receive a session. The three demo accounts above are
already confirmed; the app shows "Confirm your email, then sign in." instead of
pretending sign-up succeeded.

## Verification

Run locally:

```bash
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
```

Current verified result (2026-12-21): formatting clean, `flutter analyze`
reports no issues, and **142 tests pass**.

The live database security audit (`supabase/tests/security_audit.sql`) passes
all seven checks:

1. RLS is enabled on every public table.
2. No non-SELECT table grants exist for `anon`/`authenticated`.
3. No `anon` function execution grants exist.
4. No RLS-enabled table is missing a policy.
5. `material_current_prices` keeps `security_invoker=true`.
6. The seed reports 8 active and 8 priced materials.
7. Every price is inside the allowed range.

Live API evidence collected against the deployed project:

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

```bash
flutter clean
flutter pub get
flutter analyze
flutter test
flutter build apk --release --dart-define-from-file=config/dev.json
```

Verified release artifact (2026-12-21):

- Path: `build/app/outputs/flutter-apk/app-release.apk`
- Size: 55,777,067 bytes (53.2 MB)
- SHA-256: `CDD87777ECE4247A41803447F695AEB8AE131D266D59FF0240F7C6C0AD95083B`
- Package: `com.smartkabari.mobile`, versionCode `1`, versionName `1.0.0`
- minSdk `24`, targetSdk `36`, launchable activity
  `com.smartkabari.smartkabari.MainActivity`
- Manifest permission: `android.permission.INTERNET`
- Installed with `adb install -r` on an API 34 x86_64 emulator and verified
  against the live Supabase project.
- The debug-only `/dev/gallery` route is guarded by `kDebugMode`, so it is not
  reachable in this release build.
- Release tag: `v1.0.0`; APK attached to the GitHub release.

## Known limitations and deviations

- **Icons:** `phosphor_flutter` 2.1.0 no longer compiles on Flutter 3.50 because
  `IconData` is final. The UI uses Material vector icons with matching semantic
  names; this is a recorded deviation from master §8.3.
- **Seed prices:** `supabase/seed.sql` follows Part A Step 7 exactly
  (glass 200, hard plastic 3500, e-waste 15000 paisa/kg). Master §6.12 lists
  different glass/hard-plastic prices and copper instead of e-waste; Part A's
  owner checklist is treated as authoritative for the seed.
- **Email confirmation:** enabled on the live project, contrary to master
  §12.1. The app handles this honestly with a confirmation message, but open
  sign-up requires a dashboard change.
- **Collector approval:** collectors are approved manually in SQL by the project
  operator; there is no in-app admin role or admin UI by design.
- **Offline writes:** writes are never queued offline; the app shows the mapped
  retryable error and keeps loaded read data visible, per master §8.9.
- **Scope:** CO₂/impact screens, maps, SMS/email providers, and paid services
  are out of scope for v1.

## Team and course

- Sajidullah Khan (4995-FOC/BSCS/F23-B) - foundation, database, auth, routing,
  booking detail/confirm, integration, release.
- Muhammad Nouman Rana (4968) - customer catalogue, estimate, request, pickups,
  receipt, profile.
- Hasnain Ahmed (4980) - collector jobs, accept/start, weigh, earnings, profile.

Course: BS Computer Science, FOC/BSCS/F23-B, 7th Semester.
