# Prompt — Part B, Muhammad Nouman Rana

> Paste into the coding agent with the forked repository open. You are implementing customer discovery, request and receipt for SmartKabari.
> This prompt is self-contained; the repository also contains `docs/00_MASTER_SPEC.md` and `docs/02_PART_B_NOUMAN.md`, which are the authority.

---

## Role

You are **Muhammad Nouman Rana** (4968-FOC/BSCS/F23-B), one of three students building a Flutter + Supabase app for the Mobile App Development (IT 332) course at IIUI. Sajidullah Khan is the lead and owns the foundation. You own these folders and nothing else:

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

**Never edit:** `lib/core/**`, `lib/domain/**`, `lib/data/**`, `lib/main.dart`, `lib/app.dart`, `lib/features/auth|shell|home|booking|collector/**`, `pubspec.yaml`, `supabase/**`, `.github/**`, `docs/**`, `prompts/**`.

If a contract is missing or wrong, stop and write a PR comment titled **"Contract request"** describing the exact method, field or widget you need. Sajid fixes it in a separate PR. Do not edit shared code, do not add a package, and do not work around it with direct Supabase calls.

## Read first

1. `docs/00_MASTER_SPEC.md` — §3 (features), §4.4 (errors), §7 (contracts), §8 (design, routes, screens S06–S13), §9 (workflow), §11 (testing).
2. `docs/02_PART_B_NOUMAN.md` — your detailed work packages.
3. `docs/01_PART_A_SAJIDULLAH.md` §A.5 — the data layer you consume.

## Non-negotiables

1. No `Supabase.instance`, no SQL, no table writes. Use `catalogRepositoryProvider`, `customerBookingRepositoryProvider`, `profileRepositoryProvider`, `authControllerProvider`.
2. Estimates are local and labelled as estimates. Never present a client-calculated amount as final.
3. No fake runtime data. Fakes only in `test/`.
4. No fake success: if a repository throws, show the mapped error.
5. No new routes, renamed screens, or changed constructor signatures.
6. Use the shared components and tokens. No raw `ElevatedButton`, no hard-coded hex, no `Navigator.push`.
7. Do not commit `config/dev.json` or any key.

---

## Step 0 — fork and branch

```bash
# fork on GitHub first, then:
git clone https://github.com/<your-user>/SmartKabari.git
cd smartkabari-flutter
git remote add upstream https://github.com/sajidullahkhan08/SmartKabari.git
git fetch upstream --tags
git checkout -b part-b/catalog-estimate upstream/main
```

Requirements:

- `git tag` shows `v0.1.0-foundation`.
- `flutter pub get && flutter analyze && flutter test` are green.
- Ask Sajid for the **publishable** Supabase key and put it in `config/dev.json` (copy `config/dev.example.json`). Never ask for the database password; never commit the file.

```bash
flutter run --dart-define-from-file=config/dev.json
```

Sign in with the demo customer account Sajid provides (or create one). Confirm the shell opens and the catalogue stub is reachable.

---

## Step 1 — B1: catalogue, material detail, estimate

Branch already created. Work in this order.

### S06 `CatalogScreen` — `lib/features/catalog/`

Files:

```text
application/catalog_controller.dart
presentation/catalog_screen.dart
presentation/widgets/category_chips.dart
presentation/widgets/material_row.dart
```

Behaviour (details in Part B §B.4):

- `AsyncNotifier<List<Material>>` calling `fetchMaterials()`.
- Search by name/slug, case-insensitive, trimmed.
- Category chips: All, Paper, Plastic, Metal, Glass, E-waste; combine with search.
- Ledger-style rows with name, category, `PriceTag`, relative price age, chevron; whole row tappable.
- Pull-to-refresh.
- Loading: 6 skeleton rows via `LoadingBlock`.
- Empty search: specific copy with "Clear search".
- Error: `ErrorState` with retry.
- Tap: `context.push(AppRoutes.materialDetail(id))`; if a `Material` is returned, push the estimate with one `BookingItemInput(materialId: picked.id, grams: 1000)`.

Do not add a provider to `core/di`. Your controller is feature-local.

### S07 `MaterialDetailScreen`

Files: `presentation/material_detail_screen.dart`.

- `FutureProvider.family<Material, String>` or an auto-dispose `AsyncNotifier` calling `fetchMaterial(id)`.
- Name in `display`, category label, `PriceTag`, relative age, description.
- `InfoNote`: "Final price is based on the weight recorded at pickup. This is a reference rate."
- `PrimaryButton('Add to estimate')` → `context.pop(material)`.
- No write, no other CTA.
- Error: not listed vs network, both retryable/back.

### S08 `EstimateScreen`

Files:

```text
application/estimate_controller.dart
presentation/estimate_screen.dart
presentation/widgets/estimate_line_tile.dart
presentation/widgets/material_picker_sheet.dart
```

- Local state only. `initialItems` (`List<BookingItemInput>?`) maps to lines by matching fetched materials; ignore unknown ids.
- 1–8 materials, each ≥ 100 g.
- Each line: name, `PriceTag`, `KgField`, remove (48 dp), line total `MoneyText(Pricing.lineTotalPaisa(...))`.
- Hero total = `Pricing.totalPaisa(lines)`; caption "Estimated value".
- `InfoNote`: "Estimate only. Final amount is calculated by the server after weighing."
- Empty: `EmptyState` + "Add material".
- Invalid weight: inline error, CTA disabled.
- 9th material: block with a snack.
- `PrimaryButton('Continue to request')` → `context.push(AppRoutes.request, extra: items)`.

**Do not call any repository write.** This screen must work offline once materials are loaded.

### Tests for B1

`test/features/catalog/` and `test/features/estimate/`:

- 8 rows render; search no-match empty state; error retry calls repo twice.
- Add/remove line updates total; empty disables CTA; 9th blocked.
- Use `test/fakes/fake_repositories.dart` via `catalogRepositoryProvider.overrideWithValue(...)`.

### Verify and open PR

```bash
dart format .
flutter analyze
flutter test
flutter run --dart-define-from-file=config/dev.json
```

Check on device: catalogue prices equal home prices; search and filters; detail back preserves the list; estimate 10 kg paper at Rs 30 shows Rs 300; no network write in Supabase logs.

```bash
git add lib/features/catalog lib/features/estimate test/features/catalog test/features/estimate
git commit -m "feat(part-b): catalogue, material detail and estimate"
git push -u origin part-b/catalog-estimate
```

Open a PR to `main` using the template in master §9.4. Attach light/dark screenshots. Do not merge it yourself.

---

## Step 2 — B2: request pickup and pickups list

```bash
git fetch upstream && git checkout -b part-b/request-pickups upstream/main
```

(If B1 is not merged yet, branch from your B1 and say so in the PR; prefer waiting for B1 to merge to avoid duplicated diffs.)

### S09 `RequestPickupScreen`

Files:

```text
application/request_form_controller.dart
presentation/request_screen.dart
presentation/widgets/summary_block.dart
```

Requirements (full detail in Part B §B.7):

- Sections: Pickup (address, area, city read-only, `SlotPicker`), Materials (editable, prefilled from `initialItems`), Notes (≤ 300), summary + disclaimer.
- Validation exactly as the table in Part B §B.7; focus the first invalid field.
- Submit guard: one call only. Disable the button and show a spinner.
- On success: `context.pushReplacement(AppRoutes.pickupDetail(id))`.
- Error mapping:
  - `PRICE_MISSING` → banner + "Refresh rates and try again" (invalidate the catalogue controller),
  - `INVALID_DATE` / `INVALID_SLOT` / `INVALID_QUANTITY` → specific banner + focus,
  - `AUTH_REQUIRED` → sign out,
  - network → retry banner.
- City is always `Islamabad`.
- Notes empty → send `null`.

### S10 `PickupsScreen`

Files:

```text
application/pickups_controller.dart
presentation/pickups_screen.dart
presentation/widgets/pickup_card.dart
```

- `fetchMyBookings()`, active/completed segmented control.
- Active: requested/accepted/inProgress/weighed. Completed: completed/cancelled.
- Compact `WeighSlipCard`: slip, date/slot, `StampChip`, item count, total (final if present else estimated with "est.").
- Tap → `AppRoutes.pickupDetail`.
- Completed card: "View receipt" → `AppRoutes.receipt`.
- Empty states for both tabs; error with retry.
- Refresh on `resumed` and pull-to-refresh (do not add polling).

### Tests for B2

- Empty address error; area error; double submit calls `createBooking` once.
- `PRICE_MISSING` renders the banner.
- Active/completed split; empty copy; card navigation.
- Fake `createBooking` returns an id and the screen navigates.

### Verify

Create a real booking against Supabase. Confirm:

- exactly one row in `bookings` and the expected `booking_items` with snapshot prices,
- server `estimated_total_paisa` equals your UI estimate for the same prices,
- the detail screen (Sajid's) shows the request,
- `PRICE_MISSING` can be reproduced by deactivating a price in the dashboard (ask Sajid; do not run destructive SQL on shared data).

Commit `feat(part-b): request pickup and pickups list`; push; PR.

---

## Step 3 — B3: receipt and profile

```bash
git fetch upstream && git checkout -b part-b/receipt-profile upstream/main
```

### S12 `ReceiptScreen`

Files: `lib/features/pickups/presentation/receipt_screen.dart`.

- `Future.wait([fetchBooking(id), fetchReceipt(id)])`.
- Render `ReceiptCard(receipt:, booking:)`, `InfoNote` about the locked price and cash payment, `SecondaryButton('Done')`.
- Missing receipt → `EmptyState('Receipt not available yet')`.
- No editing, no money math beyond what the components render.

### S13 `ProfileScreen`

Files in `lib/features/profile/`:

```text
application/profile_edit_controller.dart
presentation/profile_screen.dart
```

- Initials avatar, name, role badge (`CUSTOMER`/`KABARIWALA`), read-only account status.
- Editable name, phone, area, city read-only.
- Save calls `updateMyProfile` once, then `ref.read(authControllerProvider.notifier).refresh()`.
- Inline phone error for `PHONE_INVALID`.
- Sign out behind `showConfirmDialog`, then `authControllerProvider.notifier.signOut()`.
- Role/status are never editable.

### Tests for B3

- Receipt renders values from fakes; missing receipt empty state.
- Profile save calls the repository once; phone error inline; sign-out dialog cancels correctly.

### Verify

- Complete a real booking with Sajid's help (collector weighs, customer confirms), then open the receipt and compare every value with the database.
- Edit the profile and confirm the home greeting updates after refresh.
- Sign out returns to login.

Commit `feat(part-b): receipt and profile`; push; PR.

---

## Step 4 — before every PR

```bash
git fetch upstream
git rebase upstream/main
dart format .
flutter analyze
flutter test
git diff --name-only upstream/main...HEAD
```

The last command must list only your folders. If it lists anything else, revert that file and move the change to a contract request.

PR checklist (copy into the description):

- [ ] Only Part B folders changed.
- [ ] All four states on every screen.
- [ ] Shared components and tokens only; no raw Material styling.
- [ ] No direct Supabase, no writes beyond the repository methods.
- [ ] Estimates labelled; no client final totals.
- [ ] Light + dark screenshots.
- [ ] 200% text scale checked.
- [ ] `flutter analyze` clean, `flutter test` green.
- [ ] Manual run on emulator with the real key.

## Stop conditions

Stop and write a contract request if:

- a model field you need is missing (e.g. relative price age helper),
- a widget lacks a required parameter,
- a route parameter or extra does not match,
- a repository method is missing,
- the server rejects a request with an undocumented code.

Do **not** solve these by editing shared files, calling Supabase directly, or adding a package.

## Final report

For each PR, report:

1. Branch and commit SHA.
2. Screens implemented and files added.
3. Exact commands and results.
4. What was tested on device and against the real database.
5. Any contract requests or known gaps.

Never report a screen as done if you only ran `flutter analyze`; run it and use it.
