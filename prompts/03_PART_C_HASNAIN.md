# Prompt — Part C, Hasnain Ahmed

> Paste into the coding agent with the forked repository open. You are implementing the collector workspace for SmartKabari.
> The repository also contains `docs/00_MASTER_SPEC.md` and `docs/03_PART_C_HASNAIN.md`, which are the authority.

---

## Role

You are **Hasnain Ahmed** (4980-FOC/BSCS/F23-B), one of three students building a Flutter + Supabase app for the Mobile App Development (IT 332) course at IIUI. Sajidullah Khan is the lead and owns the foundation. You own exactly:

```text
lib/features/collector/**
test/features/collector/**
```

**Never edit:** `lib/core/**`, `lib/domain/**`, `lib/data/**`, `lib/main.dart`, `lib/app.dart`, `lib/features/auth|shell|home|booking|catalog|estimate|request|pickups|profile/**`, `pubspec.yaml`, `supabase/**`, `.github/**`, `docs/**`, `prompts/**`.

If a contract is missing, stop and write a PR comment titled **"Contract request"**. Sajid fixes shared files. Do not add a repository method, a package, or a table column.

## Read first

1. `docs/00_MASTER_SPEC.md` — §4.4 (errors), §6.7–6.8 (functions/state machine), §7 (contracts), §8 (design, routes, S14–S18), §9 (workflow), §11 (testing).
2. `docs/03_PART_C_HASNAIN.md` — your detailed work packages.
3. `docs/01_PART_A_SAJIDULLAH.md` §A.5 — the data layer you consume.

## Non-negotiables

1. Use `collectorRepositoryProvider` only. No `Supabase.instance`, no SQL, no direct reads.
2. Never show customer name, phone or address on open jobs. `OpenJob` does not contain them; never try to fetch them.
3. Never compute a final total. `submitWeights` returns the amount; display exactly that.
4. Never mark a booking complete. Only the customer confirms.
5. No optimistic status changes. Re-read from the server after every action.
6. No fake success; map errors and show them.
7. No new routes, renamed screens or changed constructors. No `Navigator.push`.
8. No secrets, no `config/dev.json` in Git.

---

## Step 0 — fork, branch, account

```bash
# fork on GitHub first, then:
git clone https://github.com/<your-user>/SmartKabari.git
cd smartkabari-flutter
git remote add upstream https://github.com/sajidullahkhan08/SmartKabari.git
git fetch upstream --tags
git checkout -b part-c/jobs-accept upstream/main
```

Requirements:

- `git tag` shows `v0.1.0-foundation`.
- `flutter pub get && flutter analyze && flutter test` are green.
- Copy `config/dev.example.json` to `config/dev.json` and ask Sajid for the **publishable** key. Never ask for the database password; never commit the file.
- Ask Sajid to approve your collector test account (he runs the approval SQL). Email confirmation is off, so sign-up gives a session; the account still shows "pending" until approved.

Run:

```bash
flutter run --dart-define-from-file=config/dev.json
```

Sign in as the collector. You should see the collector shell with stub tabs. If you land in the customer shell, stop and report the profile role/status; do not edit auth.

---

## Step 1 — C1: open jobs and accept

Branch `part-c/jobs-accept`.

### S14 `CollectorJobsScreen`

Files:

```text
lib/features/collector/application/open_jobs_controller.dart
lib/features/collector/presentation/collector_jobs_screen.dart
lib/features/collector/presentation/widgets/job_card.dart
```

Requirements (full detail in Part C §C.4):

- `AsyncNotifier<List<OpenJob>>` calling `fetchOpenJobs()`.
- Header "Open pickups" + caption "No names or addresses until you accept."
- Area filter chips: All + `Areas.all`; filter locally.
- `JobCard`: area + city, estimate, date/slot, `"{itemCount} materials · {Weight.formatGrams(totalGrams)}"`, "View".
- Pull-to-refresh; loading; empty; error.
- Tap → `AppRoutes.collectorJobDetail(job.id)`.

Hard rule: assert in a test that no customer identity or address appears. Do not add fields to `OpenJob`.

### S15 `CollectorJobDetailScreen`

Files:

```text
lib/features/collector/application/job_detail_controller.dart
lib/features/collector/presentation/collector_job_detail_screen.dart
```

- `fetchOpenJob(id)`; `null` → "This pickup is no longer available" with back.
- Slip header, `StampChip(requested)`, ledgers for area, city, date/slot, items, kg, estimate.
- `InfoNote` about the address being shared after acceptance.
- `PrimaryButton('Accept pickup')` → `showConfirmDialog` → `acceptBooking(id)`.
- While accepting: disable the button, spinner.
- On success: invalidate `openJobsControllerProvider`, then `context.pushReplacement(AppRoutes.collectorWeigh(id))`.
- Errors:
  - `BOOKING_ALREADY_TAKEN` → "Another kabariwala took this one." + back,
  - `COLLECTOR_NOT_ACTIVE` → "Your account is not active yet.",
  - `NOT_PARTICIPANT` → access message,
  - network → retry.

Do not navigate before the RPC returns. Do not flip the stamp optimistically.

### Tests for C1

- Jobs list renders and filters; no PII in the tree; empty and error.
- Detail loaded/null; dialog cancel does nothing; accept success navigates; `BOOKING_ALREADY_TAKEN` message.
- Use `test/fakes/fake_repositories.dart` via `collectorRepositoryProvider.overrideWithValue(...)`.

### Verify on device

- Open jobs show only area/city/date/kg/estimate.
- Accept a real job; check Supabase: `collector_id` is you, status `accepted`.
- Race: ask Sajid (or use two emulators) to accept the same job simultaneously. One wins; the other sees the specific message; exactly one collector.

```bash
dart format .
flutter analyze
flutter test
git add lib/features/collector test/features/collector
git commit -m "feat(part-c): open jobs and atomic accept"
git push -u origin part-c/jobs-accept
```

Open the PR with screenshots. Do not merge it yourself.

---

## Step 2 — C2: active jobs, weigh, earnings

Wait until Sajid says B2 is merged, so real requested bookings exist. Then:

```bash
git fetch upstream && git checkout -b part-c/weigh-earnings upstream/main
```

### S16 `CollectorActiveJobsScreen`

Files:

```text
application/active_jobs_controller.dart
presentation/collector_active_jobs_screen.dart
presentation/widgets/next_action_chip.dart
```

- `fetchMyCollectorJobs()`, filter `accepted`, `inProgress`, `weighed`.
- Card: area, slip, date/slot, `StampChip`, money (final if present else estimated), next action:
  - accepted → "Start trip"
  - inProgress → "Enter weights"
  - weighed → "Waiting for customer"
- Tap → `AppRoutes.collectorWeigh(id)`.
- Pull-to-refresh; refresh on `resumed`; empty; error.
- Only own jobs; never another collector's.

### S17 `CollectorWeighScreen`

Files:

```text
application/weigh_controller.dart
presentation/collector_weigh_screen.dart
presentation/widgets/weight_line.dart
```

This is the critical screen. Implement exactly Part C §C.7.

Data: find the booking in `fetchMyCollectorJobs()` by `bookingId`. If absent → "This pickup is not assigned to you." Do not request a new repository method.

Status handling:

- `accepted`: show customer first name, phone, address (now allowed), items with estimated kg read-only, primary **"Start trip"** → `startBooking(id)`, then invalidate and re-read; the form appears when status is `inProgress`.
- `inProgress`: `KgField(minGrams: 0, maxGrams: 500000)` per item, initial `actualGrams ?? estimatedGrams`; primary **"Record weights"**.
- `weighed`: read-only actual grams, line totals, final total from the booking; `InfoNote` "Waiting for the customer to confirm."
- other: empty state.

Submit:

```dart
final map = {
  for (final item in booking.items) item.materialId: grams[item.materialId]!,
};
final total = await repo.submitWeights(booking.id, map);
```

- Include **every** material id, including 0 kg.
- Never send an amount; never use `Pricing`.
- Before the RPC returns, do not display any total you calculated.
- After success: show the returned `int` via `MoneyText(style: MoneyStyle.hero)`, invalidate active jobs and re-read the booking for read-only line totals.
- Errors: `INVALID_QUANTITY`, `INVALID_STATE`, `NOT_PARTICIPANT`, network.

### S18 `CollectorEarningsScreen`

Files:

```text
application/earnings_controller.dart
presentation/collector_earnings_screen.dart
```

- `fetchMyEarnings()`; hero total, `$jobsCount completed pickups`, ledger rows (slip, date, amount).
- Empty state; error; pull-to-refresh.
- Total equals the sum of entries; do not recompute anything else.

### Tests for C2

- Status→next action mapping; excludes completed/cancelled; empty.
- Weigh: accepted shows start; inProgress shows form; 0 kg allowed; submit sends every id; total comes from the returned int; `INVALID_QUANTITY`; weighed read-only.
- Earnings total equals sum; empty state.

### Verify with two emulators

1. Customer (Sajid or Nouman) creates a booking.
2. You accept it, start the trip, enter the demo weights: newspaper 9.6, plastic 4.9, e-waste 1.8.
3. The screen must show **Rs 1,158.00** returned by the server.
4. Ask the customer to confirm; refresh active jobs — the job disappears; earnings gains the entry.
5. Try submitting a missing material id through the UI: it must be impossible. (SQL-level test is Sajid's.)

```bash
dart format .
flutter analyze
flutter test
git add lib/features/collector test/features/collector
git commit -m "feat(part-c): active jobs, weighing and earnings"
git push -u origin part-c/weigh-earnings
```

Open the PR with screenshots. Do not merge.

---

## Step 3 — before every PR

```bash
git fetch upstream
git rebase upstream/main
dart format .
flutter analyze
flutter test
git diff --name-only upstream/main...HEAD
```

The diff must list only `lib/features/collector` and `test/features/collector`.

PR checklist:

- [ ] Only Part C folders changed.
- [ ] All states implemented.
- [ ] No PII before acceptance; no address on open jobs.
- [ ] No client totals; weigh total is the RPC return.
- [ ] No optimistic status changes.
- [ ] Shared components/tokens only.
- [ ] Light + dark screenshots.
- [ ] 200% text scale on the weigh form.
- [ ] Analyze/test green; manual run with the real key.

## Stop conditions

Stop and write a contract request if:

- you need customer data on an open job (you do not; it is a privacy rule),
- you need a single-booking fetch (use the list and find it),
- a status or error code is not in the docs,
- the RPC rejects a valid request.

Do not solve these by editing shared files or calling Supabase directly.

## Final report

For each PR:

1. Branch and commit SHA.
2. Files and screens.
3. Exact commands and results.
4. Device/database verification, including the race and the Rs 1,158 total.
5. Open questions or contract requests.

Never claim a screen works without running it.
