# Part B — Customer Discovery, Request and Receipt

**Owner:** Muhammad Nouman Rana · 4968-FOC/BSCS/F23-B
**Read first:** [00_MASTER_SPEC.md](./00_MASTER_SPEC.md) — all of it — then [01_PART_A_SAJIDULLAH.md](./01_PART_A_SAJIDULLAH.md) §A.4–A.5 for the contracts you consume.
**Agent prompt:** `prompts/02_PART_B_NOUMAN.md`

---

## B.0 Mission

You build the customer's path from "what is my scrap worth?" to "I have a receipt": catalogue, material detail, estimate, request pickup, pickups history, receipt and profile.

You work **only** inside:

```text
lib/features/catalog/**
lib/features/estimate/**
lib/features/request/**
lib/features/pickups/**
lib/features/profile/**
test/features/catalog/**
test/features/estimate/**
test/features/request/**
test/features/pickups/**
test/features/profile/**
```

Everything else is read-only. In particular you never edit:

`lib/core/**`, `lib/domain/**`, `lib/data/**`, `lib/main.dart`, `lib/app.dart`, `lib/features/auth/**`, `lib/features/shell/**`, `lib/features/home/**`, `lib/features/booking/**`, `pubspec.yaml`, `supabase/**`, `.github/**`.

If a contract is missing or wrong, stop and write a PR comment titled **"Contract request"**. Sajid fixes it in a separate PR. Do not work around it by editing shared code.

### Non-negotiables

1. **No direct Supabase access.** Use the repository providers only.
2. **No table writes.** `createBooking` and `updateMyProfile` are RPCs behind repositories.
3. **No final totals from the client.** Estimates are labelled as estimates; final money comes from the server.
4. **No invented data at runtime.** Fakes are for tests only.
5. **No fake success.** If the repository throws, show the error.
6. **No new packages, no new routes, no renamed classes.**

---

## B.1 Screens you deliver

| Screen | Route | Constructor contract (already created in M0) |
|---|---|---|
| S06 `CatalogScreen` | `/customer/catalog` | `const CatalogScreen({super.key})` |
| S07 `MaterialDetailScreen` | `/customer/catalog/:materialId` | `const MaterialDetailScreen({super.key, required this.materialId})` |
| S08 `EstimateScreen` | `/customer/estimate` | `const EstimateScreen({super.key, this.initialItems})` |
| S09 `RequestPickupScreen` | `/customer/request` | `const RequestPickupScreen({super.key, this.initialItems})` |
| S10 `PickupsScreen` | `/customer/pickups` | `const PickupsScreen({super.key})` |
| S12 `ReceiptScreen` | `/customer/pickups/:bookingId/receipt` | `const ReceiptScreen({super.key, required this.bookingId})` |
| S13 `ProfileScreen` | `/customer/profile` and `/collector/profile` | `const ProfileScreen({super.key})` |

`initialItems` is `List<BookingItemInput>?`, supplied by the router as `state.extra`. It is lost on a cold restart; that is acceptable. Do not persist estimate drafts.

**Do not change these constructors.** Sajid's router depends on them, and Hasnain's collector profile tab uses the same `ProfileScreen`.

---

## B.2 What you may import

```dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import 'package:smartkabari/core/widgets/widgets.dart';
import 'package:smartkabari/core/formatting/money.dart';
import 'package:smartkabari/core/formatting/weight.dart';
import 'package:smartkabari/core/formatting/dates.dart';
import 'package:smartkabari/core/pricing/estimate.dart';
import 'package:smartkabari/core/router/routes.dart';
import 'package:smartkabari/core/validators/validators.dart';
import 'package:smartkabari/core/error/app_failure.dart';
import 'package:smartkabari/core/config/areas.dart';
import 'package:smartkabari/core/config/slots.dart';
import 'package:smartkabari/domain/models/…';
import 'package:smartkabari/domain/inputs/booking_item_input.dart';
import 'package:smartkabari/domain/repositories/…';
```

You may read these providers: `catalogRepositoryProvider`, `customerBookingRepositoryProvider`, `profileRepositoryProvider`, `authControllerProvider`, `currentProfileProvider`.

You may **not** import `supabase_flutter` or `lib/data/**`.

---

## B.3 Architecture pattern per feature

```text
lib/features/<feature>/
├── application/
│   └── <feature>_controller.dart      # Riverpod, depends on repository interface
└── presentation/
    ├── <screen>.dart                  # layout + states
    └── widgets/…                      # feature-only widgets
```

Controllers are plain `AsyncNotifier`s without codegen:

```dart
final catalogControllerProvider =
    AsyncNotifierProvider<CatalogController, List<Material>>(CatalogController.new);

class CatalogController extends AsyncNotifier<List<Material>> {
  @override
  Future<List<Material>> build() =>
      ref.watch(catalogRepositoryProvider).fetchMaterials();

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(catalogRepositoryProvider).fetchMaterials(),
    );
  }
}
```

For form/selection state use a `StateNotifier`/`Notifier` with an immutable state class, or local `StatefulWidget` state if it is purely visual and never leaves the screen. Use Riverpod when two widgets need the same state (estimate tray, request form).

Every screen uses `AsyncValue.when` (or `.map`) and renders **loading, empty, error, data**. `ErrorState` takes an `AppFailure` and an `onRetry`. Never render `snapshot.error.toString()`.

---

## B.4 S06 — Catalogue

**Data:** `catalogRepositoryProvider.fetchMaterials()`.

**Layout**

- `PaperScaffold` with `SectionHeader(kicker: 'REFERENCE PRICES', title: 'Materials')`.
- Search `AppTextField` (no label visible? use label `Search`, `PhosphorIconsRegular.magnifyingGlass` prefix) filtering by name/slug, case-insensitive, trimmed.
- Category chips: All, Paper, Plastic, Metal, Glass, E-waste. Selected chip uses moss fill + paper text; unselected uses 1 px rule border.
- `ListView.builder` of `LedgerRow`-styled cards: material name, category stamp text, `PriceTag`, `updated 2 h ago` caption, chevron. The whole row is tappable, min height 64.
- Pull-to-refresh calls `refresh()`.
- Empty search: `EmptyState(icon: magnifyingGlass, title: 'Nothing matches "$query"', message: 'Try a broader word, or clear the search.', actionLabel: 'Clear search')`.
- Error: `ErrorState`.

**Navigation:** tapping a row → `context.push(AppRoutes.materialDetail(material.id))`; if the detail pops a `Material`, open the estimate with one item of 1 kg:

```dart
final picked = await context.push<Material>(AppRoutes.materialDetail(m.id));
if (picked != null && context.mounted) {
  context.push(AppRoutes.estimate, extra: [
    BookingItemInput(materialId: picked.id, grams: 1000),
  ]);
}
```

**Acceptance**

- 8 seeded materials; prices identical to home.
- Search is case-insensitive and does not hit the network.
- Filter + search combine.
- Price age is computed from `priceUpdatedAt` with `Dates.relativeAge` (add if missing → contract request).
- No write occurs.

---

## B.5 S07 — Material detail

**Data:** `fetchMaterial(materialId)`. On error show `ErrorState` with retry; on 404-style failure show "This material is no longer listed."

**Layout**

- Back button in a custom app bar (`PaperScaffold.appBar` as a `PreferredSize` with `IconButton`).
- Fraunces `display` name.
- Category as a small uppercase label.
- Large `PriceTag` (hero scale is acceptable inside `PriceTag` only if the component supports it — it does not; wrap in `MoneyText(style: MoneyStyle.hero)` plus `/kg` label, or request a `size` param via contract request. Prefer the existing `PriceTag` at body size and a separate `MoneyText` hero).
- "Reference price · updated {relative age}".
- Description body text.
- `InfoNote(text: 'Final price is based on the weight recorded at pickup. This is a reference rate.')`.
- Secondary `PrimaryButton('Add to estimate')` → `context.pop(material)`.
- No network write, no other CTA.

**Acceptance**

- Back returns to catalogue with scroll/filter state preserved (the catalogue stays in the stack).
- Add to estimate returns the material and the estimate opens with 1 kg preselected.

---

## B.6 S08 — Estimate

**Purpose:** a local-only calculator. It must never call a write RPC.

**State**

```dart
class EstimateLine {
  final Material material;
  final int grams;
}
```

Holds 1..8 lines. Starting from `initialItems`: match ids against the fetched materials; ignore unknown ids.

**Layout**

- `PaperScaffold`, title "Estimate".
- If no lines: `EmptyState(title: 'Build your estimate', message: 'Add the materials you want to sell.')` + `PrimaryButton('Add material')`.
- Each line: material name + `PriceTag`, `KgField(label: 'Weight', grams: line.grams, onChanged: …)`, remove icon button (48 dp), line total `MoneyText(Pricing.lineTotalPaisa(...))`.
- Add material: bottom sheet listing materials not already selected; disabled rows for selected ones.
- Sticky footer: `MoneyText(style: hero, paisa: total)` + caption "Estimated value", then `InfoNote(text: 'Estimate only. Final amount is calculated by the server after weighing.')`, then `PrimaryButton('Continue to request', loading: …)`.
- Total = `Pricing.totalPaisa` over lines. This is a display estimate, not a stored amount.
- Disable "Continue" when empty or any line invalid (< 100 g). Block the 9th material with a snack.

**Navigation:** `context.push(AppRoutes.request, extra: lines.map((l) => BookingItemInput(materialId: l.material.id, grams: l.grams)).toList())`.

Do not `go` — the customer must be able to come back and edit.

**Acceptance**

- 10 kg paper at Rs 30 → Rs 300; 5 kg plastic at Rs 60 → Rs 300; total Rs 600.
- Removing a line updates the total immediately.
- No network call except the material fetch.
- 200% text scale does not clip the footer.

---

## B.7 S09 — Request pickup

**Data:** `customerBookingRepositoryProvider.createBooking(input)`.

**State**

```dart
class RequestFormState {
  final String address;
  final String? area;
  final DateTime? date;
  final PickupSlot? slot;
  final String notes;
  final List<BookingItemInput> items;
}
```

Prefill items from `initialItems` (fallback: empty → show "Add materials" and a link back to estimate). City is fixed `Islamabad` and displayed read-only in a `LedgerRow`.

**Layout**

1. Section "Pickup": `AppTextField(label: 'Address', maxLines: 2, maxLength: 160)`, `AreaDropdown`, read-only city, `SlotPicker`.
2. Section "Materials": editable list; each row name + `KgField`; remove; "Add material" opens the same picker as the estimate (you may reuse a widget placed in `features/estimate/presentation/widgets/material_picker_sheet.dart`; both features are yours).
3. Section "Notes": `AppTextField(label: 'Notes (optional)', maxLines: 3, maxLength: 300)`.
4. Summary: item count, total kg, estimate `MoneyText`, `InfoNote('The final amount is calculated from the weights recorded at pickup.')`.
5. Sticky `PrimaryButton('Send request')`.

**Validation** (inline, on submit and on blur; first invalid field gets focus)

| Field | Rule | Message |
|---|---|---|
| address | trim 10–160 | "Enter the street address and house or shop number." |
| area | non-null | "Choose your area." |
| date | today..+14 | "Choose a pickup date within the next two weeks." |
| slot | non-null | "Choose a time window." |
| items | 1..8, each 100..500000 g | "Add at least one material with a valid weight." |
| notes | ≤ 300 | counter enforces |

**Submit**

```dart
Future<void> submit() async {
  if (_submitting || !_form.validate()) return;
  setState(() => _submitting = true);
  try {
    final id = await ref.read(customerBookingRepositoryProvider).createBooking(
      CreateBookingInput(
        addressLine: address.trim(),
        area: area!,
        city: 'Islamabad',
        pickupDate: date!,
        slot: slot!,
        notes: notes.trim().isEmpty ? null : notes.trim(),
        items: items,
      ),
    );
    if (!mounted) return;
    context.pushReplacement(AppRoutes.pickupDetail(id));
  } on AppFailure catch (f) {
    setState(() => _banner = f.message);
    if (f.code == 'PRICE_MISSING') {
      // offer "Refresh rates" which invalidates the catalogue controller
    }
  } finally {
    if (mounted) setState(() => _submitting = false);
  }
}
```

`_submitting` is the double-tap guard. The button is disabled and shows a spinner while true. On success the request screen is replaced, so back does not resubmit.

**Error mapping to show**

- `PRICE_MISSING` → banner + "One or more materials have no current rate. Refresh rates and try again."
- `INVALID_DATE` / `INVALID_SLOT` → banner + focus the picker.
- `INVALID_QUANTITY` → banner + focus materials.
- network → banner with "Try again".
- `AUTH_REQUIRED` → "Your session expired. Sign in again." then sign out.

**Acceptance**

- Double tap creates exactly one booking (verify count in Supabase).
- Server estimate equals the sum of line amounts for the snapshot prices.
- The new booking opens in detail with `requested` stamp.
- No address/notes are sent anywhere except `create_booking`.

---

## B.8 S10 — Pickups

**Data:** `fetchMyBookings()`; refresh on resume and pull-to-refresh.

```dart
class PickupsController extends AsyncNotifier<List<Booking>> {
  @override
  Future<List<Booking>> build() =>
      ref.watch(customerBookingRepositoryProvider).fetchMyBookings();
  Future<void> refresh() async { … }
}
```

In the screen, add a `WidgetsBindingObserver` (or `AppLifecycleListener`) that calls `refresh()` on `resumed`. This is the fallback for a dropped realtime socket; do not add a polling timer.

**Layout**

- Segmented control "Active / Completed" (custom, two options, moss underline on selected).
- Active = `requested`, `accepted`, `inProgress`, `weighed`.
- Completed = `completed`, `cancelled`.
- Each card: compact `WeighSlipCard` with slip no, `Dates.formatPickup`, `StampChip`, item count, total (final when present, otherwise estimated with "est." caption).
- Tap → `context.push(AppRoutes.pickupDetail(b.id))`.
- Completed card also offers "View receipt" → `AppRoutes.receipt(b.id)` (secondary text button inside the card). Only for `completed`.

**Empty states**

- Active: `EmptyState(title: 'No pickups yet', message: 'Estimate your scrap to get started.', actionLabel: 'Estimate value')` → estimate.
- Completed: `EmptyState(title: 'Nothing completed yet', message: 'Confirmed pickups and receipts will appear here.')`.
- Error: `ErrorState` with retry.

**Acceptance**

- Statuses land in the right tab.
- A collector acceptance (done from the other emulator) appears after pull-to-refresh or on resume without restarting the app.
- Cancelled shows the rust stamp and no receipt action.

---

## B.9 S12 — Receipt

**Data:** `fetchBooking(bookingId)` + `fetchReceipt(bookingId)`. Run both in parallel with `Future.wait`; if the receipt is missing, show `EmptyState('Receipt not available yet', ...)`.

**Layout**

`ReceiptCard(receipt: receipt, booking: booking)` inside `PaperScaffold`, then:

- `InfoNote(text: 'Price locked at booking. Payment was cash on pickup.')`
- `SecondaryButton('Done')` → `context.pop()` (or `go` to pickups if there is no back stack).

No edit controls. No money math in the screen; the component reads `receipt.amountPaisa` and booking line totals.

**Acceptance**

- Receipt number, slip number, date, parties (first names), item rows and total match the database.
- Dark mode readable.
- No way to reach this screen for a non-completed booking through the UI; if reached, `fetchReceipt` throws and the empty state shows.

---

## B.10 S13 — Profile

**Data:** read from `authControllerProvider` (`Profile`), update via `profileRepositoryProvider.updateMyProfile`, sign out via `authControllerProvider.notifier.signOut()`.

**Layout**

- Initials stamp avatar (first letters of first and last name, uppercase, in a circle/square with moss background).
- Name (Fraunces), role badge `CUSTOMER` or `KABARIWALA`, account status row (`Active`, `Pending verification`, `Suspended`).
- Editable: full name, phone, area (`AreaDropdown`), city (read-only `Islamabad`).
- `PrimaryButton('Save changes')` with loading.
- Separated at the bottom by a `PerforatedDivider`: `SecondaryButton('Sign out', danger: true)`.
- Sign out asks `showConfirmDialog` first.

**Rules**

- Role and account status are **not** editable. Do not render them as fields; show them as read-only data.
- Save calls `updateMyProfile` once, then `authControllerProvider.notifier.refresh()`; on success `showAppSnack('Profile updated.')`.
- `PHONE_INVALID` maps to the phone field error, not a global banner.
- Same screen is used in both shells; do not branch on role except for the badge.

**Acceptance**

- Saving updates the row in `profiles` and the greeting on home after refresh.
- Sign out returns to login and clears the estimate/request state.
- No way to change role or status.

---

## B.11 Tests you must write

| File | Cases |
|---|---|
| `test/features/catalog/catalog_screen_test.dart` | 8 rows render price; search empty state; error retry calls repo twice; category filter |
| `test/features/catalog/catalog_controller_test.dart` | fetch success/error; refresh replaces list |
| `test/features/estimate/estimate_screen_test.dart` | add/remove line updates total; empty disables CTA; 9th blocked |
| `test/features/request/request_screen_test.dart` | address error; area error; double submit calls create once; `PRICE_MISSING` banner |
| `test/features/pickups/pickups_screen_test.dart` | active/completed split; empty copy; tap navigates |
| `test/features/receipt/receipt_screen_test.dart` | values render; missing receipt empty state |
| `test/features/profile/profile_screen_test.dart` | save calls once; phone error inline; sign out dialog |

Use `test/fakes/fake_repositories.dart` (Sajid-owned). Override providers:

```dart
await tester.pumpWidget(ProviderScope(
  overrides: [
    catalogRepositoryProvider.overrideWithValue(fakeCatalog),
    customerBookingRepositoryProvider.overrideWithValue(fakeBookings),
  ],
  child: MaterialApp(home: CatalogScreen()),
));
```

Widget tests do not need Supabase, network or fonts beyond the bundled ones.

---

## B.12 PR plan

| PR | Branch | Contents | Depends on |
|---|---|---|---|
| B1 | `part-b/catalog-estimate` | S06, S07, S08 + tests | `v0.1.0-foundation` |
| B2 | `part-b/request-pickups` | S09, S10 + tests | B1 merged |
| B3 | `part-b/receipt-profile` | S12, S13 + tests | B2 merged |

One concern per PR. ≤ 400 changed lines excluding tests. Rebase on `upstream/main` before opening. Use the template in master §9.4. Attach light/dark screenshots for each screen.

---

## B.13 Definition of Done (every screen)

- [ ] Constructor unchanged.
- [ ] All four states implemented.
- [ ] Uses `PaperScaffold`, `PrimaryButton`, `AppTextField`, `KgField`, `MoneyText`, `StampChip`, `WeighSlipCard`, `EmptyState`, `ErrorState`, `InfoNote` — no raw Material buttons or hex colours.
- [ ] Reads through repositories; no `Supabase.instance`.
- [ ] No `insert/update/delete`; no client final totals.
- [ ] Navigation via `AppRoutes` only.
- [ ] 48 dp targets, visible labels, TalkBack labels.
- [ ] Light and dark, 200% text scale.
- [ ] `flutter analyze` clean, `flutter test` green.
- [ ] `git diff --name-only upstream/main...HEAD` lists only your folders.
- [ ] Screenshots in the PR.

---

## B.14 Common mistakes to avoid

| Mistake | Consequence |
|---|---|
| Editing `providers.dart` to add a provider | PR rejected; use a local controller |
| Computing a final total from items | Violates the server-total rule |
| Calling `createBooking` on every rebuild | Duplicate bookings; guard with `_submitting` |
| Showing `error.toString()` | Leaks internals, ugly |
| Using `Navigator.push` | Breaks the shell and router |
| Persisting the estimate across restarts | Out of scope; do not add storage |
| Adding a package for a date picker | `SlotPicker` exists |
| Renaming `EstimateScreen.initialItems` | Breaks Sajid's router |
| Showing the collector phone before acceptance | RLS blocks it anyway; do not fake it |

---

## B.15 Agent loop

1. Read this file and the master sections referenced.
2. `git fetch upstream && git rebase upstream/main`.
3. Implement one screen at a time, starting from its state model and tests.
4. `dart format . && flutter analyze && flutter test`.
5. Run the app; exercise loading/empty/error/success; toggle dark mode.
6. `git diff --name-only` — only your folders.
7. Commit `feat(part-b): …`, push, open PR against `main`.

If the agent wants to change a shared file or add a dependency, it must stop and leave a contract request in the PR.
