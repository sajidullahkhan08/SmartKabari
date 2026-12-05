# Part A — Foundation, Control and Integration

**Owner:** Sajidullah Khan · 4995-FOC/BSCS/F23-B (Team Lead)
**Read first:** [00_MASTER_SPEC.md](./00_MASTER_SPEC.md) — all of it.
**Agent prompt:** `prompts/01_PART_A_SAJIDULLAH.md`
**Bootstrap:** `prompts/00_BOOTSTRAP_SAJID.md` (run once, before this part)

---

## A.0 Mission

You build the ground everyone else stands on: the repository, the design system, the domain contracts, the database, authentication and routing, the customer booking detail/confirm path, integration, and the release. You also own every merge.

If you do your part correctly, Nouman and Hasnain never need to open a shared file. They receive:

- a compiling app,
- a themed component library,
- immutable models and repository interfaces,
- a router with their routes already registered to placeholder screens,
- a live database with working RPCs and RLS,
- a CI check that tells them when their PR breaks the build.

**You are the only person allowed to edit shared files.** This is not a status symbol; it is the mechanism that prevents conflicts.

### Non-negotiables (from master §0.1)

1. No secrets in Git. The DB password is rotated and never used by the app.
2. No admin role in the database. Administration is SQL in the dashboard.
3. No client-side totals stored or shown as final. The server returns money.
4. No direct table writes from the app. RPCs only.
5. No fake backend success. No fabricated bookings, transactions or receipts.
6. Do not claim deployment or an APK unless the artifact exists.
7. Do not touch the old Kotlin project.

---

## A.1 What you deliver

| # | Deliverable | PR branch | Gate |
|---|---|---|---|
| A0 | Bootstrap repo + scaffold + CI | `part-a/foundation` | App runs, CI green |
| A1 | Design system + gallery | `part-a/foundation` | Gallery renders both themes |
| A2 | Domain + data layer + fakes contract | `part-a/foundation` | Unit tests pass, no Supabase in features |
| A3 | SQL migrations + seed + audit | `part-a/foundation` | Audit queries pass, RLS blocks cross-user |
| A4 | Auth, router, shells, startup gate | `part-a/foundation` | Both roles land in the right shell |
| A5 | Customer home | `part-a/home` | Prices and active slip render |
| A6 | Booking detail, cancel, confirm, realtime | `part-a/booking-detail` | Confirm creates one transaction |
| A7 | Integration pass | `part-a/integration` | Race test, error mapping, a11y |
| A8 | Release | tag `v1.0.0` | APK exists and installs |

**You do not implement:** catalogue, material detail, estimate, request form, pickups list, receipt screen, profile screen, collector screens. Those belong to B and C. You only create their placeholder screens and routes.

---

## A.2 Environment

| Tool | Version | Check |
|---|---|---|
| Flutter | stable ≥ 3.24 | `flutter --version` |
| Dart | ≥ 3.5 | `dart --version` |
| Android SDK | API 34+ | `flutter doctor -v` |
| Emulator | API 34, x86_64 | `flutter emulators` |
| Supabase CLI | latest | `supabase --version` |
| Git | any | `git --version` |

Project identity:

- Dart package: `smartkabari`
- Android `applicationId`: `com.smartkabari.mobile`
- `minSdk`: 24, `targetSdk`: 34
- Android only; no iOS folder needed (keep if Flutter generates it, do not configure).

---

## A.3 Step 0 — bootstrap

Follow `prompts/00_BOOTSTRAP_SAJID.md` end to end. It creates:

- the GitHub repo and `main`,
- the Flutter project,
- `pubspec.yaml` with pinned dependencies,
- fonts and their licenses,
- the folder tree,
- the theme, components, models, repositories, fakes, router and stub screens,
- SQL migrations, seed and audit,
- CI, `.gitignore`, `README.md`, `config/dev.example.json`.

Do not start A5 until the bootstrap prompt's verification list passes. Tag `v0.1.0-foundation` only after B and C can compile against it.

### Dependencies (pin these)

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
```

Do not add `freezed`, `json_serializable`, `riverpod_generator`, `build_runner`, `google_fonts`, maps, charts, animations packages or AI SDKs. Generated files are a merge-conflict factory for three parallel agents, and runtime fonts/images break the demo offline.

`supabase_flutter` 2.18.3 is the latest stable line. Do **not** upgrade to the 3.0 dev line: its typed/codegen API is still changing. If `Supabase.initialize` in the resolved version does not accept `publishableKey`, pass the publishable key through the `anonKey` parameter — the value is the same new-style key.

---

## A.4 Work package A1 — Design system

### Files you create

```text
assets/fonts/
assets/licenses/OFL.txt
lib/core/theme/app_colors.dart
lib/core/theme/app_typography.dart
lib/core/theme/app_tokens.dart
lib/core/theme/app_theme.dart
lib/core/widgets/*.dart
lib/core/widgets/widgets.dart
lib/features/gallery/dev_gallery_screen.dart   (S19, debug only)
```

### Requirements

- Implement every token from master §8.2 exactly. No extra colours.
- `AppColors` exposes `static const` values for light and dark; a `ThemeExtension` (`KraftColors`) gives widgets access via `Theme.of(context).extension<KraftColors>()!`.
- `AppTypography` exposes `TextStyle` getters named after the type scale: `display`, `h1`, `h2`, `title`, `body`, `bodyStrong`, `label`, `caption`, `moneyXl`, `money`.
- `AppTokens` exposes `space4/8/12/16/24/32/48`, `radiusXs/Sm/Md/Lg`, durations `fast/base/slow`, and `hardShadow` (`BoxShadow(offset: Offset(2,2), blurRadius: 0, color: ink)`).
- `AppTheme.light` / `AppTheme.dark` create `ThemeData` with `scaffoldBackgroundColor`, text theme, input decoration, snackbar, dialog and icon theme. Keep Material only as a host for `TextField`, `SnackBar` and routes; every visible surface uses your components.
- Implement all widgets in master §8.4 with the exact constructor signatures. `PaperScaffold` paints a subtle procedural grain with a `CustomPainter` (≤ 1% opacity, no asset).
- `StampChip` rotates −3° to +2° deterministically by status; do not animate it.
- `PrimaryButton` uses the hard offset shadow and moves by `(2,2)` on press so the shadow collapses.
- `showConfirmDialog` returns `Future<bool>`; barrier dismiss = false.
- `widgets.dart` exports every widget. Features import only this barrel.

### Dev gallery (S19)

Route `/dev/gallery`, only when `kDebugMode`. Show: colour swatches, every type style, all buttons in default/loading/disabled, text fields with helper/error, all six `StampChip`s, a `WeighSlipCard`, a `ReceiptCard` built from a hard-coded `Receipt`/`Booking` **in the gallery only**, `EmptyState`, `ErrorState`, `LoadingBlock`, `PriceTag`, `KgField`, `SlotPicker`, `AreaDropdown`. Add a light/dark toggle. This screen is the alignment tool for B and C; it is not product data.

### Done when

- Gallery runs on the emulator in light and dark.
- `flutter analyze` clean.
- No hard-coded colour outside `app_colors.dart`.
- 200% text scale does not clip any gallery row.

---

## A.5 Work package A2 — Domain and data layer

### Domain files

```text
lib/domain/enums.dart
lib/domain/models/profile.dart
lib/domain/models/material.dart
lib/domain/models/booking.dart
lib/domain/models/booking_item.dart
lib/domain/models/open_job.dart
lib/domain/models/receipt.dart
lib/domain/models/collector_earnings.dart
lib/domain/inputs/create_booking_input.dart
lib/domain/inputs/booking_item_input.dart
lib/domain/repositories/*.dart
```

Rules:

- Pure Dart. No Flutter, no Supabase.
- Immutable `const` constructors, `factory fromMap`, no codegen, no `freezed`.
- Money fields are `int` paisa; weight fields are `int` grams. Never `double`.
- Enum wire values match Postgres exactly and throw `FormatException` on unknown values (do not silently default).
- `Booking.fromMap` must handle the nested select from master §7.4: `booking_items` may arrive as `List`, `collector` and `customer` may be `null` or a map. Map the nested customer into `customerName`/`customerPhone`; RLS only returns that profile row once a booking links the two parties, which is what makes the collector weigh screen possible.
- `BookingItem.materialName`/`materialCategory` come from the nested `materials` object.
- `Receipt.fromMap` accepts the flattened shape returned by the repository (join booking slip number in the repository, not in SQL).

### Enums

```dart
enum UserRole { customer, collector }
enum AccountStatus { pending, active, suspended }
enum BookingStatus { requested, accepted, inProgress, weighed, completed, cancelled }
enum PickupSlot { morning, afternoon, evening }
```

Provide `wire` values (`in_progress`), display labels, terminal flags, and `MoneyStyle` if not in core.

### Core logic (Sajid-owned, unit-tested)

- `Money.format(int paisa)` → `Rs 1,240`, `Rs 37.50`, no `.00`.
- `Money.formatPlain(int paisa)` for inputs without `Rs`.
- `Weight.formatGrams(int grams)` → `9.6 kg`.
- `Weight.parseKg(String)` → grams or `null`; reject negative, `NaN`, more than 3 decimals.
- `Pricing.lineTotalPaisa(grams, pricePerKgPaisa)` → `(grams * price + 500) ~/ 1000`.
- `Pricing.totalPaisa(items)` → sum.
- `Dates.formatPickup(DateTime date, PickupSlot slot)` → `Fri 6 Dec · Morning`.
- `Validators.name/phone/address/notes/grams`.
- `Areas.all` — Islamabad sectors used in the demo: `G-11`, `G-10`, `G-9`, `F-10`, `F-11`, `H-13`, `I-8`, `I-10`, `E-11`, `D-12`.
- `Slots.all` — morning/afternoon/evening with labels and wire values.

The Dart `Pricing` and the SQL `submit_weights` must produce the same numbers. Shared test vectors: `(9600, 3000) → 28800`, `(4900, 6000) → 29400`, `(1800, 32000) → 57600`, total `115800`.

### Data files

```text
lib/data/supabase/supabase_mappers.dart
lib/data/supabase/error_mapper.dart
lib/data/supabase/supabase_catalog_repository.dart
lib/data/supabase/supabase_customer_booking_repository.dart
lib/data/supabase/supabase_collector_repository.dart
lib/data/supabase/supabase_profile_repository.dart
```

- Only these files may import `supabase_flutter` (plus `main.dart` for `Supabase.initialize`).
- Every method that can fail wraps errors: `on PostgrestException`, `on AuthException`, `on SocketException`, `on TimeoutException` → `throw mapError(e)`. UI never sees a raw exception.
- `mapError` reads `PostgrestException.message` (the first token is the business code) and returns `AppFailure(code, message, isRetryable)` using master §4.4.
- `createBooking` sends only `p_address_line, p_area, p_city, p_pickup_date` (`yyyy-MM-dd`), `p_slot` (wire), `p_notes`, `p_items` (`[{material_id, grams}]`). It returns `String`.
- `watchBooking` must emit a **full** booking (with items). Implement:

```dart
Stream<Booking> watchBooking(String bookingId) {
  final client = Supabase.instance.client;
  return client
      .from('bookings')
      .stream(primaryKey: ['id'])
      .eq('id', bookingId)
      .asyncMap((_) => fetchBooking(bookingId));
}
```

  The table stream carries no items; refetching on each event keeps the model complete. Do not build a custom WebSocket.
- `fetchReceipt` joins the booking to obtain `slipNo`, then maps `transactions` fields.
- `fetchMyEarnings` reads `transactions` where `collector_id = uid`, ordered by `paid_at desc`, and computes the total in Dart from server rows (this is display aggregation of server-recorded amounts, not a transaction total).
- `supabaseClientProvider` and the four repository providers live in `lib/core/di/providers.dart`. In production they are overridden in `main.dart`; in tests they are overridden with fakes.

### Fakes

Create `test/fakes/fake_repositories.dart` (Sajid-owned). B and C may import it in tests but must not edit it; if they need a new fake method, they ask you. Fakes return deterministic data and can be configured to throw a specific `AppFailure`.

### Done when

- Unit tests for every formatter, parser and pricing vector pass.
- `grep -r "supabase_flutter" lib/features` returns nothing.
- `grep -r "\.insert(\|\.update(\|\.delete(" lib/` returns nothing.

---

## A.6 Work package A3 — Database

Follow master §6 for the full DDL. This section is the implementation order and the parts that are easy to get wrong.

### Files

```text
supabase/migrations/0001_extensions_and_enums.sql
supabase/migrations/0002_profiles_and_auth_trigger.sql
supabase/migrations/0003_materials_and_prices.sql
supabase/migrations/0004_bookings_and_transactions.sql
supabase/migrations/0005_functions_booking_flow.sql
supabase/migrations/0006_functions_read_models.sql
supabase/migrations/0007_rls_and_grants.sql
supabase/migrations/0008_realtime.sql
supabase/seed.sql
supabase/tests/security_audit.sql
supabase/config.toml
```

### Step 1 — project and link

```bash
# rotate the DB password first (dashboard → Settings → Database)
supabase init
supabase link --project-ref tvyfizasdwfexcgkixpd
supabase db push
```

The CLI asks for the password interactively. Never put it in a command, file or commit. If Docker is unavailable, paste the migrations in the SQL editor in filename order, then `seed.sql`.

### Step 2 — trigger you must get right

```sql
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer set search_path = ''
as $$
declare
  v_role   public.user_role := 'customer';
  v_name   text := btrim(coalesce(new.raw_user_meta_data->>'full_name', ''));
  v_phone  text := btrim(coalesce(new.raw_user_meta_data->>'phone', ''));
  v_city   text := btrim(coalesce(new.raw_user_meta_data->>'city', 'Islamabad'));
  v_area   text := nullif(btrim(coalesce(new.raw_user_meta_data->>'area', '')), '');
  v_status public.account_status;
begin
  if new.raw_user_meta_data->>'role' = 'collector' then
    v_role := 'collector';
  end if;

  if v_name = '' then
    raise exception 'NAME_REQUIRED' using errcode = 'P0001';
  end if;
  if v_phone !~ '^(\+92|0)3[0-9]{9}$' then
    raise exception 'PHONE_INVALID' using errcode = 'P0001';
  end if;

  v_status := case when v_role = 'collector'
                   then 'pending'::public.account_status
                   else 'active'::public.account_status end;

  insert into public.profiles (id, role, full_name, phone, city, area, account_status)
  values (new.id, v_role, v_name, v_phone, v_city, v_area, v_status);
  return new;
end;
$$;
```

The trigger **must** force collectors to `pending` regardless of what the client sends. The sign-up payload may choose the role intent; it may never choose the status.

### Step 3 — `accept_booking` exactly as master §6.7

One conditional update, `returning id into v_id`, raise `BOOKING_ALREADY_TAKEN` when null. Do not `select` first, do not use `for update` then update — the single statement is the race guarantee.

Also verify before the update:

```sql
select p.role, p.account_status into v_role, v_status
from public.profiles p where p.id = v_uid;
if v_role <> 'collector' or v_status <> 'active' then
  raise exception 'COLLECTOR_NOT_ACTIVE' using errcode = 'P0001';
end if;
```

And reject accepting your own booking (`customer_id = v_uid` → `NOT_PARTICIPANT`).

### Step 4 — `create_booking` validation order

1. caller is an active customer,
2. `v_uid` not null,
3. address 10–160 after trim,
4. area in the allowed list (server checks length and non-empty; the app uses `Areas.all`),
5. `p_pickup_date` between `current_date` and `current_date + 14`,
6. slot in `('morning','afternoon','evening')`,
7. notes `null` or ≤ 300,
8. items JSON array 1–8, unique `material_id`, grams 100–500000 integer,
9. every material exists, is active, and has a current price.

Then insert the booking with `estimated_total_paisa = 0`, insert items with the snapshot price and `line_total_paisa = round(grams × price / 1000)`, sum, update the booking, return the id.

### Step 5 — `submit_weights`

- lock the booking `for update`,
- caller must be `collector_id` and status `in_progress`,
- submitted id set must equal the item set exactly (compare sorted arrays in SQL),
- update each `actual_grams`, `line_total_paisa`,
- update `final_total_paisa`, `status = 'weighed'`, `weighed_at = now()`,
- return the total.

Never accept an amount parameter. Ignore extra keys.

### Step 6 — RLS and grants

- Enable RLS on every table.
- Policies from master §6.9, with `(select auth.uid())`.
- The `profiles` counterpart policy must join through a booking where the caller is the other participant and status is `accepted/in_progress/weighed/completed`. This is what lets the customer see the collector's name/phone only after assignment.
- `revoke all` then `grant select` only, as in master §6.10.
- No `anon` grants.
- `handle_new_user`: owned by trigger, no execute grant to clients.
- Every other function: `revoke all from public, anon` then `grant execute to authenticated`.

### Step 7 — seed

8 materials with prices in paisa: newspaper 3000, cardboard 2200, plastic bottle 6000, hard plastic 3500, iron 9000, aluminium 32000, glass 200, e-waste 15000. Use realistic descriptions and `sort_order`. Seed must be idempotent (`on conflict do nothing` / `where not exists`).

### Step 8 — verify

```bash
supabase db push
# in SQL editor:
-- 1. tables and policies exist
select tablename, policyname from pg_policies where schemaname = 'public' order by 1;
-- 2. prices visible
select * from public.material_current_prices order by sort_order;
-- 3. audit file
-- paste supabase/tests/security_audit.sql
```

Then run the cross-user `curl` matrix from master §11.4 and save the output. Do not proceed to A5 until cross-user reads return `[]` and direct PATCH returns permission denied.

### Done when

- Audit queries match expectations.
- Two test accounts exist; collector approval SQL works.
- A booking created through SQL/RPC appears for the customer and not for another customer.
- A second `accept_booking` raises `BOOKING_ALREADY_TAKEN`.

---

## A.7 Work package A4 — Auth, router, shells

### Files

```text
lib/main.dart
lib/app.dart
lib/core/config/env.dart
lib/core/config/areas.dart
lib/core/config/slots.dart
lib/core/di/providers.dart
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
lib/features/home/presentation/customer_home_screen.dart
```

### `env.dart`

```dart
class Env {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
  static bool get isConfigured => supabaseUrl.isNotEmpty && supabaseKey.isNotEmpty;
}
```

`main.dart`:

```dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!Env.isConfigured) {
    runApp(const ConfigurationErrorApp());
    return;
  }
  await Supabase.initialize(url: Env.supabaseUrl, publishableKey: Env.supabaseKey);
  runApp(const ProviderScope(child: SmartKabariApp()));
}
```

Overrides for repositories are registered in `ProviderScope(overrides: [...])` in `SmartKabariApp` or in a `bootstrapProviderScope()` helper. Keep it in one place.

### Auth controller

```dart
final authSessionProvider = StreamProvider<User?>((ref) {
  final client = Supabase.instance.client;
  return client.auth.onAuthStateChange.map((e) => e.session?.user);
});

class AuthController extends AsyncNotifier<Profile?> {
  @override
  Future<Profile?> build() async {
    final user = ref.watch(authSessionProvider).valueOrNull;
    if (user == null) return null;
    return ref.watch(profileRepositoryProvider).fetchMyProfile();
  }

  Future<void> signIn(String email, String password) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await Supabase.instance.client.auth
          .signInWithPassword(email: email, password: password);
      return ref.read(profileRepositoryProvider).fetchMyProfile();
    });
  }

  Future<void> signUp({...}) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final res = await Supabase.instance.client.auth.signUp(
        email: email,
        password: password,
        data: {
          'full_name': fullName,
          'phone': phone,
          'city': 'Islamabad',
          'area': area,
          'role': role == UserRole.collector ? 'collector' : 'customer',
        },
      );
      if (res.session == null) {
        throw const AppFailure(code: 'EMAIL_CONFIRMATION_REQUIRED', ...);
      }
      return ref.read(profileRepositoryProvider).fetchMyProfile();
    });
  }

  Future<void> signOut() async {
    await Supabase.instance.client.auth.signOut();
    state = const AsyncData(null);
  }

  Future<void> refresh() async {
    final user = Supabase.instance.client.auth.currentUser;
    state = user == null
        ? const AsyncData(null)
        : await AsyncValue.guard(
            () => ref.read(profileRepositoryProvider).fetchMyProfile());
  }
}
```

Sign-up returns a session because email confirmation is OFF (§12.1). If the session is null, show a clear "Confirm your email, then sign in" message; do not pretend to be signed in.

### Router

`routes.dart`:

```dart
abstract final class AppRoutes {
  static const login = '/login';
  static const signup = '/signup';
  static const pending = '/pending';
  static const suspended = '/suspended';
  static const customerHome = '/customer/home';
  static const catalog = '/customer/catalog';
  static String materialDetail(String id) => '/customer/catalog/$id';
  static const estimate = '/customer/estimate';
  static const request = '/customer/request';
  static const pickups = '/customer/pickups';
  static String pickupDetail(String id) => '/customer/pickups/$id';
  static String receipt(String id) => '/customer/pickups/$id/receipt';
  static const customerProfile = '/customer/profile';
  static const collectorJobs = '/collector/jobs';
  static String collectorJobDetail(String id) => '/collector/jobs/$id';
  static const collectorActive = '/collector/active';
  static String collectorWeigh(String id) => '/collector/active/$id';
  static const collectorEarnings = '/collector/earnings';
  static const collectorProfile = '/collector/profile';
  static const devGallery = '/dev/gallery';
}
```

Router structure:

- two `StatefulShellRoute.indexedStack` branches (customer, collector), each with its own `navigatorKey`,
- auth routes at root,
- focused flows at root (`estimate`, `request`, `pickupDetail`, `receipt`, `collectorJobDetail`, `collectorWeigh`),
- `errorBuilder` → `ErrorState` with "Go home",
- `redirect` implements master §8.6,
- `refreshListenable` is a `ChangeNotifier` fed by `authSessionProvider` and by `authControllerProvider` changes.

```dart
GoRouter buildRouter(Ref ref) {
  final refresh = RouterRefreshNotifier();
  ref.listen(authSessionProvider, (_, __) => refresh.notify());
  ref.listen(authControllerProvider, (_, __) => refresh.notify());

  return GoRouter(
    initialLocation: AppRoutes.customerHome,
    refreshListenable: refresh,
    redirect: (context, state) {
      final auth = ref.read(authControllerProvider);
      final path = state.matchedLocation;
      final onAuthPage = path == AppRoutes.login || path == AppRoutes.signup;

      if (auth.isLoading) return null;          // StartupGate overlays
      final profile = auth.valueOrNull;
      if (profile == null) return onAuthPage ? null : AppRoutes.login;
      if (onAuthPage) return profile.homeRoute;
      if (profile.accountStatus == AccountStatus.pending) return AppRoutes.pending;
      if (profile.accountStatus == AccountStatus.suspended) return AppRoutes.suspended;
      if (path == AppRoutes.pending || path == AppRoutes.suspended) return profile.homeRoute;

      final wantsCollector = path.startsWith('/collector');
      final wantsCustomer = path.startsWith('/customer');
      if (profile.role == UserRole.customer && wantsCollector) return AppRoutes.customerHome;
      if (profile.role == UserRole.collector && wantsCustomer) return AppRoutes.collectorJobs;
      return null;
    },
    routes: [...],
  );
}
```

Add `homeRoute` on `Profile`: active customer → customer home; active collector → jobs; pending → pending; suspended → suspended.

### Startup gate

`app.dart` watches `authControllerProvider`:

- `isLoading` or `isRefreshing` → `StartupGate` (paper background, wordmark, thin progress bar).
- `hasError` with retryable → retry screen calling `refresh()`.
- otherwise → `MaterialApp.router`.

This covers the cold-start window where a session exists but the profile has not loaded; redirect returns `null` during that window and the gate prevents showing the login screen behind it.

### Screens S01–S05

- **S01 Login** and **S02 Sign-up** use `PaperScaffold`, `AppTextField`, `PrimaryButton`, inline `ErrorState`/banner. Add `AutofillHints.email/password`; password visibility toggle; `TextInputAction.next/done`.
- Sign-up role selector is a two-option custom segmented control (not `SegmentedButton` default styling): `CUSTOMER` / `KABARIWALA`, with helper text "Kabariwala accounts are verified before accepting pickups."
- **S03 Pending** and **S04 Suspended** are full-screen, no tab bar, sign out only.
- **S05 Home** (A5) is below.

### Shells

`CustomerShell` and `CollectorShell` use `PaperScaffold` with a custom `LedgerTabBar` at the bottom and the branch `navigationShell` as the child. Tab roots are pre-created stub screens for B and C; you build only Home.

Placeholder screens must compile and show a `EmptyState` with the correct title, so B/C can replace the body without touching routing. Do **not** put feature logic in placeholders.

### Done when

- Sign up customer → home.
- Sign up collector → pending.
- Approve collector in SQL → sign out/in → collector shell.
- Direct navigation to `/collector/jobs` as a customer → customer home.
- Signed out on any protected route → login.
- No route strings outside `routes.dart`.

---

## A.8 Work package A5 — Customer home

`CustomerHomeScreen` reads:

- `profileRepositoryProvider.fetchMyProfile()` (name) via `authControllerProvider`,
- `catalogRepositoryProvider.fetchMaterials()` for three prices,
- `customerBookingRepositoryProvider.fetchMyBookings()` for the active pickup.

Layout:

1. `SectionHeader(kicker: 'SMARTKABARI', title: 'Assalam-o-Alaikum, ${firstName}')`.
2. "Today's rates" — horizontal `ListView` of `PriceTag` for the first 3–4 materials, tapping goes to the material detail route.
3. Active pickup (first booking in `requested/accepted/in_progress/weighed`) as compact `WeighSlipCard`, tapping opens `pickupDetail`.
4. Primary `PrimaryButton('Estimate value')` → `estimate`; secondary `SecondaryButton('Book a pickup')` → `request`; text link "See all rates" → `catalog`.

Use `AsyncValue.when` with `LoadingBlock`, `ErrorState` (prices only, non-blocking) and quiet empty row. Pull-to-refresh re-fetches.

Done when the numbers match the catalogue and the slip opens the detail.

---

## A.9 Work package A6 — Booking detail, confirm, realtime

Files:

```text
lib/features/booking/application/booking_detail_providers.dart
lib/features/booking/presentation/booking_detail_screen.dart
lib/features/booking/presentation/widgets/item_ledger.dart
```

Providers:

```dart
final bookingDetailProvider = StreamProvider.autoDispose.family<Booking, String>(
  (ref, id) => ref.watch(customerBookingRepositoryProvider).watchBooking(id),
);

class BookingActionController extends AutoDisposeFamilyAsyncNotifier<void, String> {
  @override
  Future<void> build(String arg) async {}

  Future<bool> cancel() async {
    state = const AsyncLoading();
    try {
      await ref.read(customerBookingRepositoryProvider).cancelBooking(arg);
      ref.invalidate(bookingDetailProvider(arg));
      state = const AsyncData(null);
      return true;
    } catch (e, st) {
      state = AsyncError(e, st);
      return false;
    }
  }

  Future<bool> confirm() async { /* same shape with confirmBooking */ }
}
```

Screen:

- `WeighSlipCard` header: slip no, `StampChip`, date/slot.
- `BookingTimeline`.
- `ItemLedger`: each row material name, estimated grams; if actual grams exist show actual and line total; snapshot `PriceTag`; dotted divider.
- Totals: estimated always; final only when `finalTotalPaisa != null`, labelled "Final (server-calculated)".
- Counterpart card: collector full name + phone only when `collectorId != null` (RLS already prevents it before assignment; still guard in UI).
- Actions by status: cancel (`requested`/`accepted`), confirm (`weighed`), view receipt (`completed`). Confirmation dialog for cancel.
- Error surfaces: `INVALID_STATE` → "This pickup has already moved on." then refresh; `NOT_PARTICIPANT` → generic access message; network → retry.
- `confirm()` success: invalidate provider, show `showAppSnack('Pickup confirmed.')`, and the receipt action appears on next frame. Do not navigate automatically.
- Never compute or display a total from items; read the booking fields.

Done when:

- Two emulators: collector submits weights, customer screen updates without manual refresh.
- Confirm creates exactly one transaction (verify in table editor).
- Double confirm shows `INVALID_STATE`, no second transaction.
- Cancel disappears after `in_progress`.

---

## A.10 Work package A7 — Integration

Checklist:

1. Merge B1, C1, B2, C2, C3 in the order from master §10.3. After each merge: `flutter analyze`, `flutter test`, run the two-role loop.
2. Exercise every failure code in master §4.4 at least once and confirm the UI message is the mapped one.
3. Run the security audit and cross-user curl matrix again on the merged `main`.
4. Run the race test and save both responses for the report.
5. Both themes on every screen; 200% text scale on the longest screen (request and weigh).
6. TalkBack pass on home, detail, jobs, weigh.
7. Fix contract drift yourself; never ask B/C to edit shared files.
8. Update `docs/00_MASTER_SPEC.md` §13.4 only if a decision changed.

Exit criteria: master §10.1 M4.

---

## A.11 Work package A8 — Release

```bash
flutter clean
flutter pub get
flutter analyze
flutter test
flutter build apk --release --dart-define-from-file=config/dev.json
```

- Verify `android/app/build/outputs/flutter-apk/app-release.apk` exists and installs (`adb install -r`).
- Verify the release build has no `/dev/gallery` entry (guard with `kDebugMode`).
- Write `README.md`: what it is, stack, setup, run, test, demo accounts (emails only, never passwords in Git), screenshots, known limitations, team and course.
- Tag `v1.0.0` and attach the APK to the GitHub release.
- Only then say "built" in the report.

---

## A.12 Part A testing checklist

| Area | Test |
|---|---|
| Money/weight/pricing | all vectors from master §11.2 |
| Validators | phone, address length, grams bounds, notes |
| Error mapper | each business code → `AppFailure` |
| Auth controller | sign-in success/failure, sign-out clears profile |
| Router redirect | 6 rows of master §8.6 table |
| Home | loading/empty/error/loaded |
| Booking detail | cancel, confirm, `INVALID_STATE`, receipt visibility |
| SQL | audit, race, illegal transitions, rounding |
| Manual | two-role loop, dark mode, 200% text, airplane mode |

---

## A.13 PR plan and merge gates

| PR | Contents | Must be green before |
|---|---|---|
| `part-a/foundation` | A1–A4 + SQL + stubs | B/C start |
| `part-a/home` | A5 | — |
| `part-a/booking-detail` | A6 | C3 demo |
| `part-a/integration` | A7 fixes | M5 |
| release | A8 | submission |

Review your own PR against master §9.6 before merging. For B/C PRs, check ownership first (`git diff --name-only`), then contracts, then states/tokens/tests.

**Merge gates**

1. CI green.
2. No shared-file edits.
3. Contracts unchanged.
4. Manual two-role run performed by you, not only by the author.
5. Screenshots attached for UI.

---

## A.14 Daily agent loop (Antigravity)

1. `git fetch upstream && git rebase upstream/main`
2. Read the current file before editing.
3. Implement one work package slice.
4. `dart format . && flutter analyze && flutter test`
5. Run the app on the emulator; exercise the changed path.
6. `git diff --name-only` — verify ownership.
7. Commit with `feat(part-a): …`.
8. Push and open/update the PR.

If the agent proposes a new package, a schema change, or a new shared file: stop. Those are your decisions, made in a contract PR, not inside a feature branch.

---

## A.15 Handoff to B and C

Before telling them to start, confirm:

- `main` has tag `v0.1.0-foundation`.
- All their routes resolve to non-crashing placeholder screens.
- `widgets.dart`, models, repositories, providers and fakes compile.
- `config/dev.example.json` is committed; `config/dev.json` is ignored.
- The database is linked, seeded, and the audit passes.
- Their part guides are present at `docs/02_PART_B_NOUMAN.md` and `docs/03_PART_C_HASNAIN.md`.

Send them: the repo URL, the tag, the branch naming table (master §9.3), and one sentence: **"Do not edit anything outside your owned folders; if a contract is missing, open a PR comment instead."**
