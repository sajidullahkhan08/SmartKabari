# Bootstrap prompt — create the foundation repository

> Paste this entire prompt into your coding agent (Antigravity or similar) with the workspace open at `D:\Non-Web Projects\SmartKabari`.
> This is a one-time task for Sajid. It creates `main` and tag `v0.1.0-foundation`.

---

## Role

You are the implementation agent for **Sajidullah Khan**, team lead of a three-person university project. You are creating the foundation of a Flutter + Supabase app called **SmartKabari**. Two other students will fork this repository and implement their own folders next week. Your output is a compiling, tested, documented skeleton that they can build on without touching shared files.

You are not building the whole product. You are building the contracts, the design system, the database, authentication, routing and placeholder screens.

## Inputs

- `REPO_URL` — the empty GitHub repository Sajid created, `https://github.com/sajidullahkhan08/SmartKabari.git`. If it is not provided, stop and ask for it. Do not invent it.
- The planning folder already contains:
  - `docs/00_MASTER_SPEC.md`
  - `docs/01_PART_A_SAJIDULLAH.md`
  - `docs/02_PART_B_NOUMAN.md`
  - `docs/03_PART_C_HASNAIN.md`
  - `prompts/…`
  - `.env`

Read `docs/00_MASTER_SPEC.md` completely before writing code. It is the source of truth. Where this prompt and the master disagree, the master wins; report the disagreement.

## Absolute rules

1. Never write a password, service-role key, JWT or secret into any file, command, log or commit. The app uses only the Supabase **publishable** key, supplied at build time.
2. The Supabase project ref is in .env file.
3. Do not claim the database is deployed or the APK exists unless you actually verified it.
4. Do not create fake data in the running app. Seed SQL is real reference data; test fakes live under `test/`.
5. Do not add packages beyond the pinned list. No code generation, no `google_fonts`, no maps, no AI SDKs.
6. The old Kotlin project next door is out of scope. Never read from or write to it.
7. If a step requires credentials you do not have (GitHub push, Supabase link/push), stop at the file creation and report exactly what remains for Sajid. Do not simulate success.

---

## Phase 0 — repository

```bash
cd "D:/Non-Web Projects/SmartKabari" # Skip if already exists/cloned
git init
git branch -M main
git remote add origin "$REPO_URL"   # skip if origin already exists
```

If the folder is already a Git repository, do not re-init; just verify the remote.

Create `.gitignore` (Flutter defaults plus):

```gitignore
# Flutter
.dart_tool/
.packages
build/
.flutter-plugins
.flutter-plugins-dependencies
*.iml

# Android
android/.gradle/
android/local.properties
android/key.properties
*.jks
*.keystore

# Supabase
.supabase/
supabase/.branches/
supabase/.temp/

# Local config and secrets
config/dev.json
.env
.env.*
*.pem

# OS / IDE
.DS_Store
Thumbs.db
.idea/
.vscode/
```

Confirm `config/dev.json` is ignored. Never commit it.

## Phase 1 — Flutter scaffold

```bash
flutter create --project-name smartkabari --org com.smartkabari --platforms=android .
```

This must not delete `docs/` or `prompts/`. Verify they still exist.

Then edit:

- `android/app/build.gradle.kts` (or `.gradle` if that is what was generated):
  - `defaultConfig.applicationId = "com.smartkabari.mobile"`
  - `defaultConfig.minSdk = 24`
  - keep the generated namespace and `MainActivity` unchanged to avoid a package-path mismatch.
- `android/app/src/main/AndroidManifest.xml`: `android:label="SmartKabari"`.
- `pubspec.yaml`: set the description, then use exactly these dependencies:

```yaml
environment:
  sdk: ^3.5.0

dependencies:
  flutter:
    sdk: flutter
  supabase_flutter: ^2.18.3
  flutter_riverpod: ^2.5.1
  go_router: ^14.2.7
  intl: ^0.19.0
  phosphor_flutter: ^2.1.0

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^4.0.0

flutter:
  uses-material-design: true
  assets:
    - assets/licenses/
  fonts:
    - family: Fraunces
      fonts:
        - asset: assets/fonts/Fraunces.ttf
    - family: InterTight
      fonts:
        - asset: assets/fonts/InterTight.ttf
    - family: IBMPlexMono
      fonts:
        - asset: assets/fonts/IBMPlexMono-Regular.ttf
        - asset: assets/fonts/IBMPlexMono-Medium.ttf
          weight: 500
```

Run `flutter pub get`. If `supabase_flutter` resolves to a 3.x prerelease, pin `2.18.3` exactly.

### Fonts

Download the OFL fonts (network required). Verify each file exists and is larger than 10 KB.

```bash
mkdir -p assets/fonts assets/licenses
curl -L -o assets/fonts/Fraunces.ttf 'https://github.com/google/fonts/raw/main/ofl/fraunces/Fraunces%5BSOFT%2CWONK%2Copsz%2Cwght%5D.ttf'
curl -L -o assets/fonts/InterTight.ttf 'https://github.com/google/fonts/raw/main/ofl/intertight/InterTight%5Bwght%5D.ttf'
curl -L -o assets/fonts/IBMPlexMono-Regular.ttf 'https://github.com/google/fonts/raw/main/ofl/ibmplexmono/IBMPlexMono-Regular.ttf'
curl -L -o assets/fonts/IBMPlexMono-Medium.ttf 'https://github.com/google/fonts/raw/main/ofl/ibmplexmono/IBMPlexMono-Medium.ttf'
curl -L -o assets/licenses/OFL-Fraunces.txt 'https://github.com/google/fonts/raw/main/ofl/fraunces/OFL.txt'
curl -L -o assets/licenses/OFL-InterTight.txt 'https://github.com/google/fonts/raw/main/ofl/intertight/OFL.txt'
curl -L -o assets/licenses/OFL-IBMPlexMono.txt 'https://github.com/google/fonts/raw/main/ofl/ibmplexmono/OFL.txt'
```

If a download fails, stop and report which URL failed. Do not substitute a runtime font package.

### Config

`config/dev.example.json` (committed):

```json
{
  "SUPABASE_URL": "https://YOUR-PROJECT-REF.supabase.co",
  "SUPABASE_PUBLISHABLE_KEY": "YOUR-PUBLISHABLE-KEY"
}
```

Copy it to `config/dev.json`, leave placeholders, and tell Sajid to fill it locally. Do not put the real key in the example.

## Phase 2 — folder tree

Create the tree from master §5.5. Empty folders should contain a file so Git tracks them only where useful; do not add `.gitkeep` noise to `lib/` feature folders that will receive real files in this phase.

## Phase 3 — core

Implement these files exactly to master specification:

```text
lib/core/config/env.dart
lib/core/config/areas.dart
lib/core/config/slots.dart
lib/core/error/app_failure.dart
lib/core/formatting/money.dart
lib/core/formatting/weight.dart
lib/core/formatting/dates.dart
lib/core/pricing/estimate.dart
lib/core/validators/validators.dart
lib/core/di/providers.dart
```

Requirements:

- `Env` reads `SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY` via `String.fromEnvironment`; `isConfigured` is true only when both are non-empty.
- `Money.format` produces `Rs 1,240`, `Rs 37.50`; no `.00`; comma grouping; integer arithmetic only.
- `Weight.parseKg` returns grams or `null`; rejects negative, `NaN`, > 3 decimals.
- `Pricing.lineTotalPaisa(grams, pricePerKgPaisa) => (grams * pricePerKgPaisa + 500) ~/ 1000`.
- `Areas.all` = `['G-11','G-10','G-9','F-10','F-11','H-13','I-8','I-10','E-11','D-12']`.
- `Slots.all` = morning/afternoon/evening with `wire` (`morning`…) and labels.
- `AppFailure` has `code`, `message`, `isRetryable`; `const` constructor; `toString` returns the message only.
- `providers.dart` declares `supabaseClientProvider`, the four repository providers (throwing `UnimplementedError` by default), and keeps `currentProfileProvider` derived from `authControllerProvider`.

Add unit tests for money, weight, pricing and validators under `test/core/` before moving on. `flutter test` must pass.

## Phase 4 — theme and components

Implement master §8.2–8.4 literally:

```text
lib/core/theme/app_colors.dart
lib/core/theme/app_typography.dart
lib/core/theme/app_tokens.dart
lib/core/theme/app_theme.dart
lib/core/widgets/*.dart
lib/core/widgets/widgets.dart
```

Rules:

- All colours from master §8.2. No extra colours, no hard-coded hex outside `app_colors.dart`.
- `KraftColors` as a `ThemeExtension` with light and dark instances.
- `AppTypography` getters named after the scale: `display`, `h1`, `h2`, `title`, `body`, `bodyStrong`, `label`, `caption`, `moneyXl`, `money`.
- Implement **every** widget in §8.4 with the exact constructor signature: `PaperScaffold`, `SectionHeader`, `LedgerTabBar`, `PrimaryButton`, `SecondaryButton`, `AppTextField`, `KgField`, `MoneyText`, `StampChip`, `WeighSlipCard`, `ReceiptCard`, `PerforatedDivider`, `LedgerRow`, `BookingTimeline`, `EmptyState`, `ErrorState`, `LoadingBlock`, `AreaDropdown`, `SlotPicker`, `PriceTag`, `InfoNote`, `showAppSnack`, `showConfirmDialog`.
- `PaperScaffold` paints procedural paper grain with a `CustomPainter` at ≤ 1% opacity. No image asset.
- `PrimaryButton` uses a hard `Offset(2,2)` ink shadow, blur 0, and shifts on press.
- `PerforatedDivider` is a dotted painter.
- `StampChip` applies a deterministic small rotation per status.
- `ReceiptCard` takes a `Receipt` and a `Booking`; it performs no lookups.
- Everything is exported by `widgets.dart`; features import only that barrel.

Build `lib/features/gallery/dev_gallery_screen.dart` (S19) showing colours, type, controls, stamps, slip, receipt, empty/error/loading, with a light/dark toggle. It is reachable only in debug via `/dev/gallery`.

Run the app on an emulator (or at minimum `flutter analyze`) and fix overflow at 200% text scale (`flutter run` → device settings → font size).

## Phase 5 — domain

Create the files listed in master §7.6–7.7 and Part A §A.5:

```text
lib/domain/enums.dart
lib/domain/models/profile.dart
lib/domain/models/material.dart
lib/domain/models/booking.dart
lib/domain/models/booking_item.dart
lib/domain/models/open_job.dart
lib/domain/models/receipt.dart
lib/domain/models/collector_earnings.dart
lib/domain/inputs/booking_item_input.dart
lib/domain/inputs/create_booking_input.dart
lib/domain/repositories/catalog_repository.dart
lib/domain/repositories/customer_booking_repository.dart
lib/domain/repositories/collector_repository.dart
lib/domain/repositories/profile_repository.dart
```

Rules:

- Pure Dart, immutable, `const`, `factory fromMap`, no codegen.
- Money `int` paisa, weight `int` grams; no `double` for money.
- Enum wire values exactly as Postgres; throw `FormatException` on unknown.
- `Booking.fromMap` handles nested `booking_items`, `collector` and `customer`; map them to `collectorName/collectorPhone` and `customerName/customerPhone`.
- `Booking` also exposes convenience getters used by UI: `isActive`, `isTerminal`, `canCancel`, `canConfirm`, `firstNameOfCollector` (null-safe).
- Repository interfaces match master §7.6 character for character. This is the contract B and C code against.

Do not implement the Supabase repositories yet.

Also create `test/fakes/fake_repositories.dart`. It must provide configurable in-memory implementations of all four repository interfaces (seed lists, a `failure` field to throw a specific `AppFailure`, recorded calls, and a way to push a booking update into `watchBooking`). B and C import this file in their tests; they may not edit it. Make it deterministic and free of Flutter widget imports where possible.

## Phase 6 — data layer

Create:

```text
lib/data/supabase/error_mapper.dart
lib/data/supabase/supabase_mappers.dart
lib/data/supabase/supabase_catalog_repository.dart
lib/data/supabase/supabase_customer_booking_repository.dart
lib/data/supabase/supabase_collector_repository.dart
lib/data/supabase/supabase_profile_repository.dart
```

Critical details:

- Only `lib/data/supabase/**` and `lib/main.dart` may import `supabase_flutter`.
- `error_mapper.dart`:

```dart
AppFailure mapError(Object error) {
  if (error is PostgrestException) {
    final code = error.message.split(RegExp(r'[\s:]')).first;
    return AppFailure(
      code: code,
      message: _businessMessage(code),
      isRetryable: code == 'NETWORK' || code == 'TIMEOUT',
    );
  }
  if (error is AuthException) { … }
  if (error is SocketException || error is TimeoutException) { … }
  return const AppFailure(code: 'UNKNOWN', message: 'Something went wrong.', isRetryable: true);
}
```

`_businessMessage` maps the codes in master §4.4. Never expose a raw exception message to the UI.

- `createBooking` calls `rpc('create_booking', params: {...})`, formats the date as `yyyy-MM-dd`, sends `p_items` as a JSON list, returns the uuid as `String`.
- `watchBooking` must refetch the full booking on each table event:

```dart
Stream<Booking> watchBooking(String bookingId) => Supabase.instance.client
    .from('bookings')
    .stream(primaryKey: ['id'])
    .eq('id', bookingId)
    .asyncMap((_) => fetchBooking(bookingId));
```

- `fetchMyBookings` uses the exact select in master §7.4, including the `customer:` join.
- `fetchOpenJobs` calls `rpc('list_open_jobs')`; `fetchOpenJob` calls `rpc('get_open_job', params: {'p_booking_id': id})` and handles `null`.
- `fetchMyEarnings` reads transactions for the current collector and sums `amount_paisa` in Dart from server rows.
- `ProfileRepository.signOut()` calls `Supabase.instance.client.auth.signOut()`.

Write tests for `mapError` and the mappers with representative maps. No network tests.

## Phase 7 — auth, router, shells, stubs

Create:

```text
lib/main.dart
lib/app.dart
lib/core/router/routes.dart
lib/core/router/app_router.dart
lib/features/auth/application/auth_controller.dart
lib/features/auth/presentation/login_screen.dart
lib/features/auth/presentation/signup_screen.dart
lib/features/auth/presentation/pending_approval_screen.dart
lib/features/auth/presentation/suspended_screen.dart
lib/features/auth/presentation/startup_gate.dart
lib/features/shell/presentation/customer_shell.dart
lib/features/shell/presentation/collector_shell.dart
lib/features/home/presentation/customer_home_screen.dart          # placeholder body; Part A fills it later
lib/features/booking/presentation/booking_detail_screen.dart      # placeholder until Part A
lib/features/catalog/presentation/catalog_screen.dart             # stub
lib/features/catalog/presentation/material_detail_screen.dart     # stub
lib/features/estimate/presentation/estimate_screen.dart           # stub
lib/features/request/presentation/request_screen.dart             # stub
lib/features/pickups/presentation/pickups_screen.dart             # stub
lib/features/pickups/presentation/receipt_screen.dart             # stub
lib/features/profile/presentation/profile_screen.dart             # stub
lib/features/collector/presentation/collector_jobs_screen.dart    # stub
lib/features/collector/presentation/collector_job_detail_screen.dart
lib/features/collector/presentation/collector_active_jobs_screen.dart
lib/features/collector/presentation/collector_weigh_screen.dart
lib/features/collector/presentation/collector_earnings_screen.dart
```

`main.dart`:

```dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!Env.isConfigured) {
    runApp(const ConfigurationErrorApp());
    return;
  }
  await Supabase.initialize(
    url: Env.supabaseUrl,
    publishableKey: Env.supabaseKey,
  );
  runApp(const ProviderScope(child: SmartKabariApp()));
}
```

If the resolved 2.18.x version does not accept `publishableKey`, use `anonKey: Env.supabaseKey` with the same value. Do not add a second key.

`app.dart`:

- override the four repository providers with the Supabase implementations,
- watch `authControllerProvider`; show `StartupGate` while loading, a retry screen on error, otherwise `MaterialApp.router`,
- register `AppTheme.light` and `AppTheme.dark`, `themeMode: ThemeMode.system`,
- title `SmartKabari`, debug banner off.

`routes.dart`: implement every static path and builder from master §8.6 exactly (see Part A §A.7 for the code).

`app_router.dart`:

- `StatefulShellRoute.indexedStack` for customer and collector,
- root-level auth and focused-flow routes,
- `redirect` exactly as master §8.6 (session/profile/status/role rules),
- `refreshListenable` fed by auth stream and auth controller changes,
- `errorBuilder` → themed error screen with "Go home".

Screen stubs must compile, use `PaperScaffold`, and show `EmptyState` with the correct title. Do not implement business logic. Constructors must match the table in Part B/C so their agents never edit the router:

```dart
const CatalogScreen({super.key});
const MaterialDetailScreen({super.key, required this.materialId});
const EstimateScreen({super.key, this.initialItems});
const RequestPickupScreen({super.key, this.initialItems});
const PickupsScreen({super.key});
const ReceiptScreen({super.key, required this.bookingId});
const ProfileScreen({super.key});
const CollectorJobsScreen({super.key});
const CollectorJobDetailScreen({super.key, required this.bookingId});
const CollectorActiveJobsScreen({super.key});
const CollectorWeighScreen({super.key, required this.bookingId});
const CollectorEarningsScreen({super.key});
```

Shells use `LedgerTabBar` with the tab sets from master §8.5 and render the `StatefulNavigationShell`.

Auth screens:

- S01 email/password, inline error, loading button, link to sign-up.
- S02 full name, phone, email, password, role selector (Customer/Kabariwala), helper text about verification.
- Sign-up metadata: `full_name`, `phone`, `city: 'Islamabad'`, `area`, `role` (`customer` | `collector`).
- If `signUp` returns no session, show "Confirm your email, then sign in" — do not fake a login.
- Sign out available on pending/suspended.

`AuthController` exposes `signIn`, `signUp`, `signOut` and `refresh`. `signOut` calls the Supabase auth sign-out and sets the state to `AsyncData(null)`; the router then redirects to `/login`. `currentProfileProvider` is a simple `Provider<AsyncValue<Profile?>>` derived from `authControllerProvider`.

Do not write the Postgres trigger's logic in Dart. The role intent is metadata; the trigger decides status.

## Phase 8 — database files

Create, in order, the migrations and support files from master §6.11. The full DDL is in master §6; the parts that must not be improvised:

- `handle_new_user` (Part A §A.6 Step 2): forces collector → `pending`, validates phone, inserts profile.
- `accept_booking`: one conditional update with `returning id`; raise `BOOKING_ALREADY_TAKEN`.
- `create_booking`: validation order and price snapshot.
- `submit_weights`: exact item set; integer rounding.
- `confirm_booking`: state guard + one transaction.
- RLS matrix and grants exactly as master §6.9–6.10.
- `0008_realtime.sql` adds `bookings` to `supabase_realtime`.
- `seed.sql`: 8 materials with paisa prices, idempotent.
- `tests/security_audit.sql`: the checks from master §6.13.

Do **not** run `supabase db push` unless Sajid has already linked the project and can type the password interactively. Creating migration files is not deployment. If `supabase` is not installed or the project is not linked, stop and report:

> "Migrations created at supabase/migrations. Not applied. Sajid must run `supabase link` and `supabase db push`."

Never put the password in a command or file.

## Phase 9 — CI, README, config example

`.github/workflows/ci.yml`:

```yaml
name: ci
on:
  pull_request:
  push:
    branches: [main]
jobs:
  analyze-test:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: subosito/flutter-action@v2
        with:
          channel: stable
          cache: true
      - run: flutter pub get
      - run: dart format --output=none --set-exit-if-changed lib test
      - run: flutter analyze
      - run: flutter test
```

No secrets in CI. No Supabase calls from CI.

`README.md` must include: what the app is, the stack, prerequisites, `config/dev.json` setup, run command with `--dart-define-from-file`, test command, folder ownership table, branch/PR workflow link to the docs, team names and course, current status, and a clear "not yet deployed" note if true.

## Phase 10 — verification (do not skip)

Run and record the exact output:

```bash
flutter pub get
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
flutter run --dart-define-from-file=config/dev.json   # only if the key is present
```

Acceptance:

- [ ] `flutter analyze` reports zero issues.
- [ ] `flutter test` passes (money, weight, pricing, validators, error mapper, auth router redirect if unit-testable).
- [ ] App boots with the real key and shows the login screen.
- [ ] Wrong password shows a mapped error, not a crash.
- [ ] Customer sign-up lands on `/customer/home` (or the startup gate then home).
- [ ] Collector sign-up lands on `/pending`.
- [ ] Every B/C route opens its stub without a router exception.
- [ ] `/dev/gallery` renders in debug; dark toggle works.
- [ ] No secrets in `git status` or `git diff`.
- [ ] `docs/` and `prompts/` are present in the repo.

If the database is applied:

- [ ] `list_open_jobs` returns an empty table, not an error.
- [ ] `security_audit.sql` passes.
- [ ] Cross-user curl matrix returns `[]` and permission denied as expected.

## Phase 11 — commit and handoff

```bash
git add .
git status                      # inspect: no config/dev.json, no secrets
git commit -m "feat(foundation): scaffold app, design system, contracts, schema"
git push -u origin main
git tag -a v0.1.0-foundation -m "Foundation for parts B and C"
git push origin v0.1.0-foundation
```

Only push if `REPO_URL` is set and authentication works. If push fails, report the exact error; do not force-push.

Final report to Sajid:

1. Files created, grouped by area.
2. Commands run and their real results.
3. What is **not** done: migrations applied? key filled? APK built? (Answer honestly.)
4. The three things Sajid must do next:
   - rotate the DB password and never share it again,
   - apply migrations and seed, then run the audit,
   - fill `config/dev.json` with the publishable key.
5. The tag and commit SHA.

## Stop conditions

Stop and ask if:

- `REPO_URL` is missing,
- a font download fails,
- `supabase_flutter` cannot resolve without a 3.x prerelease,
- a required screen contract conflicts with the docs,
- applying migrations would require a password you do not have.

Do not "make it work" by faking a backend, inventing a package API, or deleting docs.
