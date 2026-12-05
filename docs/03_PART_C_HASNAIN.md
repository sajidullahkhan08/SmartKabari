# Part C — Collector Workspace

**Owner:** Hasnain Ahmed · 4980-FOC/BSCS/F23-B
**Read first:** [00_MASTER_SPEC.md](./00_MASTER_SPEC.md) — all of it — then [01_PART_A_SAJIDULLAH.md](./01_PART_A_SAJIDULLAH.md) §A.5 for the contracts you consume.
**Agent prompt:** `prompts/03_PART_C_HASNAIN.md`

---

## C.0 Mission

You build the kabariwala's side: browse open pickups without seeing private details, accept one atomically, start the trip, record weights, and see earnings.

You work **only** inside:

```text
lib/features/collector/**
test/features/collector/**
```

Everything else is read-only. You never edit:

`lib/core/**`, `lib/domain/**`, `lib/data/**`, `lib/main.dart`, `lib/app.dart`, `lib/features/*` other than `collector`, `pubspec.yaml`, `supabase/**`, `.github/**`.

If a contract is missing, stop and leave a **"Contract request"** PR comment for Sajid. Do not add a repository method, column or RPC yourself.

### Non-negotiables

1. Use `collectorRepositoryProvider` only; never `Supabase.instance`.
2. Never show customer name, phone or address on the open-jobs list or job detail before acceptance. The data does not exist in `OpenJob`; do not try to fetch it.
3. Never accept on behalf of someone else; the server derives the collector from the JWT.
4. Never compute a total. The weigh RPC returns the final amount; display what it returns.
5. Never mark a job complete. Only the customer confirms.
6. No fake success, no optimistic status changes that the server did not return.
7. No new packages, routes or renamed classes.

---

## C.1 Screens you deliver

| Screen | Route | Constructor contract (already created in M0) |
|---|---|---|
| S14 `CollectorJobsScreen` | `/collector/jobs` | `const CollectorJobsScreen({super.key})` |
| S15 `CollectorJobDetailScreen` | `/collector/jobs/:bookingId` | `const CollectorJobDetailScreen({super.key, required this.bookingId})` |
| S16 `CollectorActiveJobsScreen` | `/collector/active` | `const CollectorActiveJobsScreen({super.key})` |
| S17 `CollectorWeighScreen` | `/collector/active/:bookingId` | `const CollectorWeighScreen({super.key, required this.bookingId})` |
| S18 `CollectorEarningsScreen` | `/collector/earnings` | `const CollectorEarningsScreen({super.key})` |

Do not change these constructors. Sajid's router builds them.

---

## C.2 Repository methods you use

```dart
Future<List<OpenJob>> fetchOpenJobs();
Future<OpenJob?> fetchOpenJob(String bookingId);
Future<List<Booking>> fetchMyCollectorJobs();
Future<void> acceptBooking(String bookingId);
Future<void> startBooking(String bookingId);
Future<int> submitWeights(String bookingId, Map<String, int> gramsByMaterialId);
Future<CollectorEarnings> fetchMyEarnings();
```

There is **no** single-booking fetch for collectors. In the weigh screen, get the booking from `fetchMyCollectorJobs()` and find it by id. If it is not in the list, show "This pickup is not assigned to you." That is the contract; do not request a new method for convenience.

`submitWeights` requires a key for **every** booked material, including materials the customer did not hand over (send `0`).

---

## C.3 Feature structure

```text
lib/features/collector/
├── application/
│   ├── open_jobs_controller.dart
│   ├── job_detail_controller.dart
│   ├── active_jobs_controller.dart
│   ├── weigh_controller.dart
│   └── earnings_controller.dart
└── presentation/
    ├── collector_jobs_screen.dart
    ├── collector_job_detail_screen.dart
    ├── collector_active_jobs_screen.dart
    ├── collector_weigh_screen.dart
    ├── collector_earnings_screen.dart
    └── widgets/
        ├── job_card.dart
        ├── weight_line.dart
        └── next_action_chip.dart
```

Controllers follow the Part B pattern: `AsyncNotifier`, repository in `build()`, `refresh()` via `AsyncValue.guard`. All screens use `PaperScaffold`, `SectionHeader`, `StampChip`, `MoneyText`, `EmptyState`, `ErrorState`, `InfoNote`, `PrimaryButton`.

---

## C.4 S14 — Open jobs

**Data:** `fetchOpenJobs()`.

**Controller**

```dart
final openJobsControllerProvider =
    AsyncNotifierProvider<OpenJobsController, List<OpenJob>>(OpenJobsController.new);

class OpenJobsController extends AsyncNotifier<List<OpenJob>> {
  @override
  Future<List<OpenJob>> build() =>
      ref.watch(collectorRepositoryProvider).fetchOpenJobs();

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(collectorRepositoryProvider).fetchOpenJobs(),
    );
  }
}
```

**Layout**

- `SectionHeader(kicker: 'MARKET', title: 'Open pickups')` with a caption "No names or addresses until you accept."
- Area filter row: `All` + `Areas.all` chips, horizontally scrollable. Filter locally on `job.area`.
- `ListView.builder` of `JobCard`:
  - top row: area + city, then `MoneyText(estimatedTotalPaisa)`.
  - second row: `Dates.formatPickup(pickupDate, slot)`.
  - third row: `${itemCount} materials · ${Weight.formatGrams(totalGrams)}`.
  - trailing "View" text + chevron; whole card tappable.
- Pull-to-refresh.
- Empty: `EmptyState(icon: PhosphorIconsRegular.tray, title: 'No open pickups right now', message: 'Pull to refresh or check again in a few minutes.')`.
- Error: `ErrorState`.

**Hard rule:** the card must never render `customerName`, `customerPhone`, `addressLine` or `notes`. `OpenJob` has none; if the agent tries to add a field, stop.

**Acceptance**

- Only `requested` jobs appear (server guarantees).
- Values match the customer's request.
- Filter works offline against the loaded list.
- Tapping opens detail with the same values.

---

## C.5 S15 — Job detail and accept

**Data:** `fetchOpenJob(bookingId)`. A `null` result means the job is gone or no longer available.

**States**

| State | UI |
|---|---|
| loading | `LoadingBlock` |
| null | `EmptyState('This pickup is no longer available', 'Another kabariwala may have taken it.')` + "Back to jobs" |
| error | `ErrorState` |
| loaded | details + accept CTA |

**Layout**

- Back app bar.
- `WeighSlipCard` header with slip no and `StampChip(status: requested)`.
- `LedgerRow`s: area, city, date/slot, items, total weight, estimate.
- `InfoNote(icon: lock, text: 'Exact address and customer contact are shared after you accept.')`.
- `PrimaryButton('Accept pickup')`.

**Accept flow**

```dart
Future<void> accept() async {
  final ok = await showConfirmDialog(
    context,
    title: 'Accept this pickup?',
    message: 'You are committing to collect ${job.totalGrams ~/ 1000} kg in ${job.area}.',
    confirmLabel: 'Accept',
  );
  if (!ok) return;

  setState(() => _accepting = true);
  try {
    await ref.read(collectorRepositoryProvider).acceptBooking(job.id);
    ref.invalidate(openJobsControllerProvider);
    if (mounted) context.pushReplacement(AppRoutes.collectorWeigh(job.id));
  } on AppFailure catch (f) {
    switch (f.code) {
      case 'BOOKING_ALREADY_TAKEN':
        // "Another kabariwala took this one." + Back to jobs
      case 'COLLECTOR_NOT_ACTIVE':
        // "Your account is not active yet."
      case 'NOT_PARTICIPANT':
        // generic access message
      default:
        // banner with retry
    }
  } finally {
    if (mounted) setState(() => _accepting = false);
  }
}
```

The button is disabled while `_accepting`. Do not navigate before the RPC returns. Do not flip the stamp optimistically.

**Race behaviour to verify:** a second device accepts the same job → this device shows "Another kabariwala took this one." and returns to the list; the database has exactly one `collector_id`.

**Acceptance**

- Confirm dialog is required; cancel does nothing.
- Success replaces the route so back does not return to an unaccepted detail.
- Every error code above is reachable in a test and has a specific message.

---

## C.6 S16 — Active jobs

**Data:** `fetchMyCollectorJobs()`, filtered to `accepted`, `inProgress`, `weighed`.

**Layout**

- `SectionHeader(kicker: 'ASSIGNED', title: 'Active pickups')`.
- Cards: area, slip no, date/slot, `StampChip`, `MoneyText` (estimated until final exists), and a `NextActionChip`:
  - `accepted` → "Start trip" → `AppRoutes.collectorWeigh(id)`
  - `inProgress` → "Enter weights" → same route
  - `weighed` → "Waiting for customer" (not tappable, or opens weigh in read-only)
- Tap card → weigh/read-only screen.
- Pull-to-refresh; refresh on `resumed` to catch customer confirmation.
- Empty: `EmptyState(title: 'No active pickups', message: 'Accepted pickups will appear here.')`.
- Error: `ErrorState`.

Do not include `completed`/`cancelled`; those are history and are not part of v1 collector navigation. (Earnings covers paid jobs.)

**Acceptance**

- Only own jobs; a collector never sees another collector's accepted job.
- Status chip and next action agree with the database.
- After customer confirmation, the job leaves this list on refresh.

---

## C.7 S17 — Weigh

This is the most sensitive screen. Read all of it before coding.

**Data:** find the booking in `fetchMyCollectorJobs()` by `bookingId`.

**Status handling**

| Status | UI |
|---|---|
| `accepted` | Customer name/phone/address (now visible), item list with estimated kg (read-only), primary **"Start trip"** |
| `inProgress` | Same header, editable `KgField` per item, primary **"Record weights"** |
| `weighed` | Read-only actual grams, line totals, final total from the booking; `InfoNote('Waiting for the customer to confirm.')` |
| other | `EmptyState('This pickup is not ready for weighing')` |

**Header after acceptance**

- Customer first name + phone (from `booking.customerName` / `booking.customerPhone`, now legal because the booking links both parties under RLS).
- Full `addressLine`, area, city.
- Date/slot, slip no, `StampChip`.
- `InfoNote('Record the weight for every material, including items the customer did not hand over. Enter 0 for those.')`.

**Start trip**

```dart
await ref.read(collectorRepositoryProvider).startBooking(bookingId);
ref.invalidate(activeJobsControllerProvider);
// re-read the booking; status is now in_progress and the form appears
```

**Weight form**

- One `WeightLine` per `BookingItem`: material name, snapshot `PriceTag`, `KgField(minGrams: 0, maxGrams: 500000, grams: current)`.
- Initial value per item: `actualGrams ?? estimatedGrams`.
- A "same as estimated" reset action per row is optional.
- Show line totals **only after** the server returns (read-only state). Before that, show "Final amount is calculated after you record weights."
- Submit button disabled while submitting.

```dart
Future<void> submitWeights() async {
  final map = <String, int>{
    for (final item in booking.items) item.materialId: _grams[item.materialId]!,
  };
  if (map.length != booking.items.length) return; // programmer guard
  setState(() => _submitting = true);
  try {
    final total = await ref.read(collectorRepositoryProvider)
        .submitWeights(booking.id, map);
    ref.invalidate(activeJobsControllerProvider);
    setState(() {
      _serverTotalPaisa = total;
      _submitted = true;
    });
  } on AppFailure catch (f) {
    // INVALID_QUANTITY -> "Weights must be between 0 and 500 kg."
    // INVALID_STATE   -> "This pickup already moved on." + refresh
    // NOT_PARTICIPANT -> access message
    // network         -> retry banner
  } finally {
    if (mounted) setState(() => _submitting = false);
  }
}
```

After success, re-read the booking (invalidate provider) so the read-only item totals come from the database, not from Dart. The returned integer is displayed as `MoneyText(style: MoneyStyle.hero)` labelled "Final total".

**Hard rules**

- Never call `Pricing` here.
- Never display a calculated total before the RPC result.
- Never send an amount.
- Never set status locally; re-read.
- All keys must be present, including zeros.

**Acceptance**

- Weights 9.6 / 4.9 / 1.8 kg on the demo booking produce `Rs 1,158.00` from the server.
- Omitting a material id is impossible through the UI; a direct RPC call with a missing id fails (tested in SQL).
- A 0 kg line shows `Rs 0` and keeps the total correct.
- `INVALID_STATE` after the customer cancels shows a clear message and refresh.

---

## C.8 S18 — Earnings

**Data:** `fetchMyEarnings()`.

**Layout**

- `SectionHeader(kicker: 'LEDGER', title: 'Earnings')`.
- Hero `MoneyText(style: moneyXl, paisa: totalPaisa)` + caption "$jobsCount completed pickups".
- `PerforatedDivider`.
- List of `LedgerRow`s: slip no + date on the left, amount on the right (mono). Group not required.
- Empty: `EmptyState(title: 'No earnings yet', message: 'Earnings appear here after a customer confirms a pickup.')`.
- Error: `ErrorState`.
- Pull-to-refresh.

Compute nothing beyond the values in `CollectorEarnings`; the total is the sum of server-recorded transaction amounts returned by the repository.

**Acceptance**

- Total equals the sum of visible entries.
- After the customer confirms in the other emulator, refresh shows the new entry.
- Cancelled/unconfirmed jobs never appear.

---

## C.9 Tests you must write

| File | Cases |
|---|---|
| `test/features/collector/jobs_screen_test.dart` | cards render; no `customerName`/`phone`/`address` keys anywhere; area filter; empty; error |
| `test/features/collector/job_detail_test.dart` | loaded; null job empty state; accept success navigates; `BOOKING_ALREADY_TAKEN` message; dialog cancel does nothing |
| `test/features/collector/active_jobs_test.dart` | status→next action mapping; excludes completed/cancelled; empty |
| `test/features/collector/weigh_test.dart` | accepted shows start; inProgress shows form; 0 kg allowed; submit sends every id; total comes from returned int; `INVALID_QUANTITY`; weighed read-only |
| `test/features/collector/earnings_test.dart` | total equals sum; empty state; entry renders |

Use `test/fakes/fake_repositories.dart` (Sajid-owned) via `collectorRepositoryProvider.overrideWithValue(fake)`. Do not create fakes that duplicate it; if a method is missing, request it.

For the "no PII" test, assert that the widget tree contains no text matching the fake customer's phone/name/address, and that the screen only consumes `OpenJob`.

---

## C.10 PR plan

| PR | Branch | Contents | Depends on |
|---|---|---|---|
| C1 | `part-c/jobs-accept` | S14, S15 + tests | `v0.1.0-foundation` |
| C2 | `part-c/weigh-earnings` | S16, S17, S18 + tests | B2 merged (real bookings exist) |

Merge C1 after B1 (catalogue) so the app has a coherent shell; merge C2 after B2 so you can test with a real requested booking. Rebase on `upstream/main` before each push. One concern per PR, ≤ 400 lines excluding tests, PR template from master §9.4.

---

## C.11 Definition of Done (every screen)

- [ ] Constructor unchanged.
- [ ] Loading, empty, error, data states.
- [ ] Uses the shared components and tokens; no raw buttons or hex.
- [ ] Reads only through `collectorRepositoryProvider`.
- [ ] No writes except the documented RPC methods.
- [ ] No customer identity before acceptance; no address on open jobs.
- [ ] No client total; the weigh total is the RPC return.
- [ ] Navigation via `AppRoutes`.
- [ ] 48 dp targets and TalkBack labels.
- [ ] Light and dark; 200% text scale on the weigh form.
- [ ] `flutter analyze` clean; `flutter test` green.
- [ ] `git diff --name-only upstream/main...HEAD` lists only `lib/features/collector` and `test/features/collector`.
- [ ] Screenshots in the PR.

---

## C.12 Common mistakes to avoid

| Mistake | Consequence |
|---|---|
| Adding `customerName` to `OpenJob` | Privacy violation; rejected |
| Reading `bookings` directly to get an address | RLS blocks it, and it is the wrong layer |
| Setting `status = weighed` locally after submit | UI lies if the RPC failed |
| Using `Pricing` in the weigh screen | Violates server-total rule |
| Sending only changed materials | RPC rejects; every id is required |
| Allowing negative grams | `INVALID_QUANTITY` |
| Navigating before `acceptBooking` returns | Race loser sees a success screen |
| Adding a repository method | Contract change; rejected |
| Showing "Waiting for customer" as a button | It is a state, not an action |

---

## C.13 Agent loop

1. Read this file and the referenced master sections.
2. `git fetch upstream && git rebase upstream/main`.
3. Implement one screen with its controller and tests.
4. `dart format . && flutter analyze && flutter test`.
5. Run two emulators: customer + collector; exercise the full loop.
6. `git diff --name-only` — only your two folders.
7. Commit `feat(part-c): …`, push, open the PR against `main`.

If the agent wants to change shared code, add a package, or invent an endpoint, it must stop and write a contract request in the PR.
