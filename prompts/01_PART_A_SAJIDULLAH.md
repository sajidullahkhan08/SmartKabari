# Prompt — Part A, Sajidullah (control and integration)

> Paste into the coding agent with the repository open. This prompt assumes the bootstrap (`prompts/00_BOOTSTRAP_SAJID.md`) has already produced tag `v0.1.0-foundation`.
> You are Sajidullah Khan, team lead. You own shared files, contracts, merges and release.

---

## Role and context

You are implementing **Part A** of SmartKabari, a Flutter + Supabase course project. Three students work in parallel; you own the foundation and every critical path. Your teammates will fork this repository and implement only their folders:

- Nouman: `lib/features/catalog|estimate|request|pickups|profile`
- Hasnain: `lib/features/collector`

You may edit anything, but every shared-file edit must be deliberate: it changes a contract that two other people depend on. Prefer fixing your own layer to asking them to change theirs.

Read before coding:

1. `docs/00_MASTER_SPEC.md` — all sections, especially §5, §6, §7, §8.6–8.7, §9, §10, §11.
2. `docs/01_PART_A_SAJIDULLAH.md` — your work packages and acceptance criteria.
3. `docs/02_PART_B_NOUMAN.md` and `docs/03_PART_C_HASNAIN.md` — so you know what they consume.

## Absolute rules

1. No secrets in the repo. The app uses only the publishable key from `config/dev.json` (`--dart-define-from-file`).
2. No admin role. No client totals. No direct table writes. RPC only.
3. No fake success. If a repository call fails, surface it.
4. Do not claim deployment or an APK unless you verified the artifact.
5. Do not modify the old Kotlin project.
6. Migrations are immutable once merged; fix forward with a new file.
7. Never merge a PR that touches another owner's folders without a contract reason.

---

## Step 0 — verify the foundation

```bash
git checkout main
git pull
flutter pub get
flutter analyze
flutter test
```

If the foundation is missing or broken, stop and run `prompts/00_BOOTSTRAP_SAJID.md` first. Do not build on a red baseline.

Verify the contracts exist exactly:

- `lib/core/widgets/widgets.dart` exports all §8.4 components.
- `lib/domain/repositories/*.dart` match master §7.6.
- `lib/core/router/routes.dart` has every path from §8.6.
- All B/C routes open stub screens.
- `supabase/migrations/0001…0008` and `seed.sql` exist.

If any of these is missing, fix it in a `part-a/contract-fix` branch before feature work.

---

## Step 1 — branch and home

```bash
git checkout -b part-a/home main
```

Implement `CustomerHomeScreen` per Part A §A.8:

- greeting from `currentProfileProvider` (first name),
- 3–4 prices from `catalogRepositoryProvider`,
- active pickup from `customerBookingRepositoryProvider.fetchMyBookings()`,
- actions to estimate, request, catalogue,
- loading/empty/error states,
- pull-to-refresh.

Rules:

- Do not compute money; use `MoneyText`.
- Do not call Supabase directly.
- Do not add a provider to `core/di/providers.dart` unless it is a genuinely shared contract; a screen-local controller belongs in `lib/features/home/application/`.
- If prices fail but the profile loads, show the home with a non-blocking price error; do not blank the screen.

Tests in `test/features/home/`:

- loading, loaded, empty active pickup,
- price error banner + retry,
- tap active slip navigates to `AppRoutes.pickupDetail`,
- tap CTA navigates to estimate/request.

Run `dart format . && flutter analyze && flutter test`. Commit `feat(part-a): customer home`. Open a PR to `main` and, per your own rules, do not merge until the checklist passes.

---

## Step 2 — booking detail, cancel, confirm, realtime

```bash
git checkout -b part-a/booking-detail main
```

Implement `lib/features/booking/application/booking_detail_providers.dart` and `booking_detail_screen.dart` per Part A §A.9.

Requirements:

1. `bookingDetailProvider` is a `StreamProvider.autoDispose.family<Booking, String>` backed by `watchBooking`. The repository refetches the full booking on each table event; do not build a partial booking from the stream row.
2. `BookingActionController` (auto-dispose family) exposes `cancel()` and `confirm()` returning `bool`. Both call the repository, then invalidate `bookingDetailProvider(id)`.
3. The screen renders:
   - slip header with `StampChip`,
   - `BookingTimeline`,
   - item ledger: material, estimated grams, actual grams when present, snapshot price, line total when present,
   - estimated total always; final total only when non-null, labelled "Final (server-calculated)",
   - collector card only when `collectorId != null` (name + phone),
   - actions by status: cancel for `requested`/`accepted`, confirm for `weighed`, receipt link for `completed`,
   - confirmation dialog before cancel.
4. Error mapping:
   - `INVALID_STATE` → "This pickup has already moved on." then invalidate and refresh,
   - `NOT_PARTICIPANT` → "You do not have access to this pickup.",
   - `NETWORK`/`TIMEOUT` → retry banner.
5. Confirm success: snack "Pickup confirmed." and the receipt action appears after the provider refresh. Do not navigate automatically and do not show a receipt that was not fetched.
6. Realtime: open the screen on the customer emulator, submit weights from the collector emulator, and watch the status and totals update without pull-to-refresh. If the socket drops, the last data stays and manual refresh works.

Tests:

- `confirm` calls the repository once and invalidates,
- `INVALID_STATE` shows the specific message,
- double tap confirm does not call twice,
- cancel hidden for `in_progress`,
- totals read from the booking, never recomputed,
- collector card hidden when `collectorId == null`.

Manual verification with two accounts and a real booking:

```sql
select b.status, b.final_total_paisa, t.amount_paisa
from bookings b left join transactions t on t.booking_id = b.id
where b.id = '<id>';
```

After confirm: exactly one transaction, amount equals `final_total_paisa`.

Commit `feat(part-a): booking detail, confirm and realtime`. Open the PR.

---

## Step 3 — review and merge B/C

Merge order from master §10.3: **B1 → C1 → B2 → C2 → C3**. After each merge, on `main`:

```bash
flutter pub get
flutter analyze
flutter test
```

Then run the two-role loop yourself:

1. Customer creates a booking.
2. Collector sees it in open jobs (no PII).
3. Collector accepts; customer detail updates.
4. Collector starts and weighs.
5. Customer sees the server total and confirms.
6. Receipt exists; earnings include the job.

Reject a PR when:

- it touches files outside the owner's folders,
- it renames a contract class, field or constructor,
- it computes a final total in Dart,
- it calls `Supabase.instance` outside `lib/data`,
- it shows a success state without a completed server call,
- it adds a dependency without your approval,
- it leaves loading/empty/error states missing.

For a rejection, comment with the specific file and rule; do not silently fix their feature code unless it is a one-line integration issue you own.

If a contract must change, do it in `part-a/contract-fix`, update the docs (`00_MASTER_SPEC.md` §7 or §8 and the affected part guide), merge it first, then tell both owners to rebase. Never change a contract inside a feature PR.

---

## Step 4 — integration pass

```bash
git checkout -b part-a/integration main
```

Complete Part A §A.10:

1. Exercise every error code in master §4.4 on a real call and confirm the UI message is mapped. Fix the mapper, not the screen, when a message is wrong.
2. Re-run `supabase/tests/security_audit.sql` and the cross-user curl matrix from master §11.4 on merged `main`. Save the outputs in the PR description.
3. Race test: two collectors accept the same booking. One succeeds, one gets `BOOKING_ALREADY_TAKEN`; exactly one `collector_id`.
4. Illegal transitions: accept → accept, start on `requested`, weigh on `accepted`, confirm on `in_progress`, cancel on `weighed`. Each returns `INVALID_STATE` or the documented code.
5. Rounding: 9.6 kg × Rs 30, 4.9 × Rs 60, 1.8 × Rs 320 → Rs 1,158.00.
6. Both themes on every screen; 200% text scale on request and weigh; TalkBack on home, detail, jobs, weigh.
7. Offline: airplane mode during accept and confirm — error + retry, no fake success.

Fix only integration-level defects. If a defect belongs to B/C, open an issue and assign it; do not rewrite their screens unless the demo is blocked and they are unavailable. If you must touch their folder, do it in a separate commit with a clear message and tell them.

Commit `fix(part-a): integration hardening`. Merge after CI and your checklist.

---

## Step 5 — demo data and docs

- Create two real accounts (customer and collector) through the app. Do not insert fake auth users.
- Approve the collector with the SQL from master §12.4.
- Create one real requested booking for the race demo, and one completed booking with a real transaction for the receipt/earnings demo.
- Update `README.md` with screenshots (light and dark), the setup steps, and known limitations. Never put passwords in the README; use "see team chat".
- Keep `docs/00_MASTER_SPEC.md` §13.4 decision log current.

---

## Step 6 — release

```bash
flutter clean
flutter pub get
flutter analyze
flutter test
flutter build apk --release --dart-define-from-file=config/dev.json
ls -l android/app/build/outputs/flutter-apk/app-release.apk
```

Verify:

- the file exists and is > 10 MB,
- `adb install -r` succeeds on a clean emulator,
- sign-in and the full loop work in the release build,
- `/dev/gallery` is not reachable,
- no `config/dev.json` is committed (`git status`).

Only then:

```bash
git tag -a v1.0.0 -m "SmartKabari v1.0.0 course release"
git push origin v1.0.0
```

Attach the APK to the GitHub release. If the build fails, report the exact error; do not claim a release.

---

## Report format

At the end of each work package, report:

1. Branch and commit SHA.
2. Files changed (grouped).
3. Commands run with real results (`analyze`, `test`, manual checks).
4. What was verified on device, and what was not.
5. Open issues and who owns them.

Do not summarize unrun verification as success.
