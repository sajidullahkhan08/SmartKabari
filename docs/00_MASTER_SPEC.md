# SmartKabari — Master Product & Engineering Specification

**Flutter + Supabase · IT 332 Mobile App Development · Semester Project**

| Item             | Value                                                                              |
| ---------------- | ---------------------------------------------------------------------------------- |
| Course           | Mobile App Development (IT 332)                                                    |
| Programme        | BS Computer Science, FOC/BSCS/F23-B, 7th Semester                                  |
| University       | International Islamic University Islamabad (IIUI)                                  |
| Team             | Sajidullah Khan (4995) — Lead · Muhammad Nouman Rana (4968) · Hasnain Ahmed (4980) |
| Product          | SmartKabari — scrap pickup, weighed honestly                                       |
| Stack            | Flutter (Android) · Supabase (Postgres, Auth, Realtime)                            |
| Document version | 1.0                                                                                |
| Date             | 2026-12-05                                                                         |
| Status           | Approved for implementation                                                        |
| Repository       | `SmartKabari`                                                                      |

---

## 0. How to use this document

This is the **single source of truth**. If a part guide, a prompt, a PR or a chat message contradicts this document, this document wins unless Sajidullah Khan records a new decision in §13.4.

### Reading order

| Reader           | Must read                               | Then                           |
| ---------------- | --------------------------------------- | ------------------------------ |
| Everyone         | §0–§5, §6.1–6.4, §7.6–7.7, §8.1–8.6, §9 | Own part guide                 |
| Sajid (Part A)   | Everything                              | `docs/01_PART_A_SAJIDULLAH.md` |
| Nouman (Part B)  | §0–§5, §6.4, §7.6–7.8, §8, §9           | `docs/02_PART_B_NOUMAN.md`     |
| Hasnain (Part C) | §0–§5, §6.4, §7.6–7.8, §8, §9           | `docs/03_PART_C_HASNAIN.md`    |

### 0.1 Non-negotiable engineering rules

These rules are product requirements, not suggestions. A PR that violates one is rejected.

1. **No secrets in the repository.** Only the Supabase URL and the _publishable_ (formerly "anon") key may reach the client. The `service_role` secret, database password, and any private key must never appear in code, docs, prompts, commits, or screen recordings.
2. **Money is never calculated by the client for writing.** The app may show a clearly-labelled _estimate_; every stored amount (`estimated_total_paisa`, `line_total_paisa`, `final_total_paisa`, `amount_paisa`) is computed inside Postgres.
3. **Clients never write business tables directly.** `bookings`, `booking_items`, `transactions` and `profiles` have **no** `INSERT`/`UPDATE`/`DELETE` grants for `anon` or `authenticated`. All writes go through `SECURITY DEFINER` functions that re-check the caller.
4. **No administrator role exists on `profiles`.** Roles are only `customer` and `collector`. Administrative access is a separate `public.admin_users` allowlist keyed by `auth.users(id)`, seeded manually via SQL only, with no client write grants or self-promotion path. Admin-only `SECURITY DEFINER` RPCs re-check `public.is_admin()`, block self-actions, require a 3–300 character reason, and append to `public.admin_audit_log`. The in-app Admin Review console is limited to Kabariwala approve/reject/suspend/reactivate; catalogue and prices still use SQL.
5. **RLS is enabled on every table in `public`.** Default deny. A table without RLS is a release blocker.
6. **No fake backend success.** No mock repositories at runtime, no fabricated bookings, no "demo mode" that pretends to save. Fakes are allowed **only** inside `test/`.
7. **No fabricated records or claims.** Seed data is labelled as seed data. If something is not implemented or not verified, say so in the README and the viva.
8. **Privacy minimisation.** Collect only full name, phone, city, area. No CNIC, no documents, no photos, no live location, no continuous tracking. A phone number is visible to the counterpart only while a booking is `accepted`, `in_progress`, `weighed` or `completed`.
9. **No environmental claims without a cited factor.** CO₂/impact screens are out of scope for v1.
10. **Free tools only.** No paid AI APIs, no paid maps, no paid SMS/email providers, no paid backend. The whole project must run on Supabase Free + Flutter open source.
11. **Accessibility is part of "beautiful".** 48 dp touch targets, 4.5:1 text contrast, no colour-only status, reduced-motion support, TalkBack labels.
12. **Honest verification.** A feature is "done" only when it was run on an emulator/device and the evidence (command output, screenshot, test name) is in the PR.

### 0.2 Supabase Credentials

They are in the .env file.

---

## 1. Product overview

### 1.1 The problem

In Pakistani cities, households and small shops sell scrap through informal channels. The seller does not know today's rate, cannot compare collectors, has no written record of weight, and is paid an amount nobody can reconstruct afterwards. Collectors, in turn, waste trips on requests that are not ready, and have no reliable queue of nearby work.

### 1.2 The product

SmartKabari is an Android app that makes the transaction **legible**:

1. The customer sees **admin-published reference prices** per material.
2. The customer estimates value and books a **pickup slot** with a list of materials and approximate weights.
3. A verified collector sees the request (area and size only — not the customer's identity), and **atomically accepts** it.
4. The collector records **actual weights**; the server computes line totals from the **price snapshot taken at booking time**.
5. The customer reviews the breakdown and **confirms**, which records a cash payment and produces a **numbered receipt**.
6. Both parties keep a permanent history.

The app is deliberately small: **one complete loop, done honestly**, rather than ten half-features.

### 1.3 Course framing

The project must demonstrate, in a 10-minute demo and a viva:

- a real relational schema with constraints and indexes;
- server-side authorisation (RLS) and server-side money;
- concurrency safety (two collectors, one booking);
- a coherent design system, not default Material;
- a collaborative Git workflow with three contributors and reviewed PRs.

### 1.4 Primary demo narrative

Ayesha (customer, G-11) has 10 kg newspaper, 5 kg plastic bottles and 2 kg aluminium.
Rashid (collector, I-8) is active in the same city.

1. Ayesha signs in and opens **Materials & prices**: paper Rs 30/kg, plastic Rs 60/kg, aluminium Rs 320/kg.
2. She estimates **Rs 1,240** and requests a pickup for tomorrow morning at her address.
3. Rashid opens **Jobs**, sees "G-11 · 17 kg · ~Rs 1,240", and accepts.
4. Ayesha's booking screen flips to "Rashid is assigned" in realtime.
5. Rashid starts the trip, weighs: paper 9.6 kg, plastic 4.9 kg, aluminium 1.8 kg.
6. The server computes **Rs 1,158.00** from the booking's price snapshot and shows it to both.
7. Ayesha confirms cash payment; a receipt `SKR-…` appears in **Pickups**; Rashid sees it in **Earnings**.

The demo also shows a **failed race**: two emulators open the same job; the second accept shows "Another kabariwala took this one" and refreshes — proving the atomic claim.

### 1.5 Success criteria for v1

| #   | Criterion                                                        | Evidence                             |
| --- | ---------------------------------------------------------------- | ------------------------------------ |
| S1  | End-to-end loop on two Android emulators (customer + collector)  | Screen recording + PR screenshots    |
| S2  | Totals match a hand calculation to the paisa                     | Unit tests + SQL test output         |
| S3  | Two simultaneous accepts produce exactly one winner              | Two-emulator test, DB row count      |
| S4  | Customer B cannot read customer A's bookings via REST            | `curl` matrix output                 |
| S5  | No write grants to `anon`/`authenticated` on business tables     | `security_audit.sql` output          |
| S6  | `flutter analyze` clean and `flutter test` green                 | CI run                               |
| S7  | Design system applied with zero hardcoded hex in feature screens | Review checklist                     |
| S8  | APK builds and installs                                          | `flutter build apk --release` output |

### 1.6 Scope

**In scope (v1):**

| Area       | Included                                                                                                        |
| ---------- | --------------------------------------------------------------------------------------------------------------- |
| Identity   | Email/password sign-up and sign-in; role chosen at sign-up (`customer` or `collector`); collector approval gate |
| Catalogue  | 8 seeded materials, categories, current reference price, last-updated time                                      |
| Estimate   | Local, labelled estimate; no write                                                                              |
| Request    | Address, area, city, pickup date + 3-hour slot, notes, 1–8 materials with approximate kg                        |
| Assignment | Verified collector sees open jobs (area + size only); atomic accept                                             |
| Execution  | Start trip, enter actual grams per material, server total from snapshot                                         |
| Completion | Customer confirms cash payment; numbered receipt; history for both                                              |
| Earnings   | Collector's completed transactions and gross total                                                              |
| Platform   | RLS, RPC-only writes, realtime status, dark/light theme, accessibility                                          |

**Out of scope (v1) — do not build, do not stub, do not promise:**

business/recycler marketplace; proposals and deals; a public web dashboard or general catalogue admin UI (the hidden in-app Admin Review console is limited to Kabariwala approval and audit); disputes; online payments; push notifications; live GPS tracking; maps; photos/avatars/document uploads; ratings/reviews; chat; CO₂/impact analytics; Urdu localisation; multi-city; offline write queue; iOS/web/desktop builds; AI features of any kind.

> Out-of-scope items are documented here so agents do not "helpfully" add them. A PR adding one is rejected.

---

## 2. Team, roles and responsibilities

### 2.1 Operating model

Sajidullah Khan is **product owner, architect, database owner, integrator and release manager**. Nouman and Hasnain own **disjoint feature folders** and ship reviewed PRs. No one else edits shared foundation files.

### 2.2 RACI

`R` = responsible, `A` = accountable, `C` = consulted, `I` = informed.

| Workstream                          | Sajid | Nouman | Hasnain |
| ----------------------------------- | ----- | ------ | ------- |
| Product scope, PRD, acceptance      | A/R   | C      | C       |
| Architecture, routing, DI, theme    | A/R   | I      | I       |
| Supabase schema, RPC, RLS, seed     | A/R   | I      | I       |
| Auth, role gate, shells, home       | A/R   | I      | I       |
| Catalogue + estimate UI             | A     | R      | I       |
| Pickup request UI                   | A     | R      | I       |
| Customer pickup history + receipt   | A     | R      | I       |
| Profile screen                      | A     | R      | I       |
| Collector jobs + accept UI          | A     | I      | R       |
| Weigh + active jobs + earnings UI   | A     | I      | R       |
| Booking detail + confirm (customer) | A/R   | I      | I       |
| Integration, merge, release         | A/R   | I      | I       |
| Testing (own modules)               | A     | R      | R       |
| DB/RLS verification                 | A/R   | I      | C       |
| Demo script and viva                | A/R   | C      | C       |

### 2.3 Time budget assumption

Six working weeks plus a buffer. If a student cannot finish a module, the module is **cut**, not faked. Sajid decides the cut in §10.4.

---

## 3. Product requirements (PRD)

### 3.1 Personas

**Ayesha Khan — customer.** 34, schoolteacher, G-11 Islamabad. Sells household scrap every 2–3 months. Wants to know the rate before someone comes, and wants proof of weight. Uses a mid-range Android phone on mobile data. Low tolerance for forms; will abandon a flow that asks for unnecessary data.

**Rashid Ali — collector (kabariwala).** 41, independent collector with a Suzuki pickup, I-8. Wants a queue of nearby jobs that are actually ready, with an idea of size before driving. Needs the address only after accepting. Does not want to calculate totals by hand.

**Sajid — operator (not a profile role).** Manages materials, reference prices and the `admin_users` allowlist through the Supabase SQL editor. Kabariwala approval/suspension happens in the hidden in-app Admin Review console backed by admin-only RPCs and an audit log.

### 3.2 Jobs to be done

| Actor  | Job                                       | Success signal                                             |
| ------ | ----------------------------------------- | ---------------------------------------------------------- |
| Ayesha | "Know what my scrap is worth today."      | Sees a reference price and an estimate in under 60 seconds |
| Ayesha | "Get someone reliable to collect it."     | Pickup accepted by a verified collector                    |
| Ayesha | "Know I was paid the right amount."       | Server total + numbered receipt                            |
| Rashid | "Find work near me without wasted trips." | Open jobs list with area, size, value                      |
| Rashid | "Get the job before someone else."        | Atomic accept with a clear loser message                   |
| Rashid | "Record weights once, correctly."         | Weigh form + server total                                  |
| Sajid  | "Change a price without shipping an app." | Insert a new `material_prices` row                         |

### 3.3 Customer journey

1. **First run** → sign up (name, phone, email, password, role = customer) → customer shell.
2. **Home** → greeting, latest prices strip, active pickup (if any), actions: _Estimate_, _Request pickup_, _Materials_.
3. **Catalogue** → search, category filter, price per kg + "updated 2 h ago".
4. **Estimate** → add materials and kg → running estimate with disclaimer.
5. **Request** → address, area, date, slot, notes → submit → booking detail.
6. **Waiting** → status "Looking for a kabariwala"; realtime flips to "Rashid is assigned".
7. **Weighed** → breakdown with snapshot prices, final total, "Confirm & record cash payment".
8. **Completed** → receipt screen, history entry.
9. **Failure paths** → no collector yet (empty state + cancel), network loss (retry, no data loss in form), price missing (blocking error), duplicate submit (button disabled).

### 3.4 Collector journey

1. **First run** → sign up with role = collector → "Verification pending" screen (cannot accept jobs).
2. After Sajid approves → collector shell.
3. **Jobs** → open requests in city, filter by area, cards show area, material count, total kg, estimated value, date/slot. No customer name, phone or street address.
4. **Job detail** → same information + accept. Race loser sees a specific message.
5. **Active** → accepted / in progress / weighed jobs.
6. **Weigh** → start trip → enter grams per material (prefilled with estimate) → submit → server total (read-only).
7. **Earnings** → completed jobs and gross total.

### 3.5 Feature list

Priority: **P0** = required for the demo; **P1** = required for a complete submission; **P2** = stretch, only after everything else is green.

| ID   | Feature                            | Priority | Owner                          | Acceptance summary                                                         |
| ---- | ---------------------------------- | -------- | ------------------------------ | -------------------------------------------------------------------------- |
| F-01 | Email/password auth + role sign-up | P0       | Sajid                          | New user lands in the correct shell; wrong password shows a specific error |
| F-02 | Collector approval gate            | P0       | Sajid                          | `pending` collector cannot accept; sees pending screen                     |
| F-03 | Profile view/edit                  | P1       | Nouman                         | Name/phone/area update persists; role/status cannot change                 |
| F-04 | Materials catalogue                | P0       | Nouman                         | 8 seeded materials with current price and updated time; search + category  |
| F-05 | Estimate calculator                | P0       | Nouman                         | Correct integer-paisa total; labelled "estimate"; no DB write              |
| F-06 | Pickup request                     | P0       | Nouman                         | Server returns booking id; invalid input blocked; snapshot stored          |
| F-07 | Open jobs browsing                 | P0       | Hasnain                        | Only `requested` jobs; no PII; area filter                                 |
| F-08 | Atomic accept                      | P0       | Hasnain (UI) / Sajid (RPC)     | Exactly one winner under a race                                            |
| F-09 | Start trip                         | P1       | Hasnain                        | `accepted → in_progress` only by assigned collector                        |
| F-10 | Weigh + server total               | P0       | Hasnain (UI) / Sajid (RPC)     | Final total computed from snapshot; UI never calculates it                 |
| F-11 | Confirm + receipt                  | P0       | Sajid                          | `weighed → completed`, one transaction, unique receipt number              |
| F-12 | History + realtime                 | P0       | Nouman (list) / Sajid (detail) | Status updates without pull-to-refresh                                     |
| F-13 | Earnings                           | P1       | Hasnain                        | Gross total equals sum of completed transactions                           |
| F-14 | RLS + grants                       | P0       | Sajid                          | Security audit passes; cross-user reads return zero rows                   |
| F-15 | Design system + accessibility      | P1       | All (own screens)              | Tokens only, 48 dp, contrast, TalkBack labels                              |

### 3.6 Acceptance criteria for P0 features

**F-01 Auth**

- Given a new email/phone/name and role, when I sign up, then an `auth.users` row and a `profiles` row exist with the chosen role.
- Given a collector sign-up, when I land, then I see the pending screen, not the collector shell.
- Given a wrong password, when I submit, then I see "Email or password is incorrect." and stay on the screen.

**F-04 Catalogue**

- Given seeded prices, when I open Materials, then each material shows `Rs <price>/kg` and a relative updated time.
- Given a search term with no matches, then a specific empty state appears (not a blank screen).

**F-05 Estimate**

- Given 10 kg paper at Rs 30/kg, when I add it, then the running total increases by exactly `3000` paisa.
- Given any estimate screen, then the text "Final amount is calculated by the server after weighing." is visible.

**F-06 Request**

- Given a valid form, when I submit once, then exactly one booking and its items are created and the price snapshot equals the current reference price.
- Given a double tap, then only one request is sent (button disabled while loading).
- Given a material with no current price, then submission is rejected with a clear message and nothing is written.

**F-07/F-08 Jobs**

- Given a `requested` booking, when a collector opens Jobs, then the card shows area, total kg and estimate — never name, phone or street.
- Given two collectors accepting simultaneously, then exactly one booking row has `collector_id` set and the other call raises `BOOKING_ALREADY_TAKEN`.

**F-10 Weigh**

- Given actual grams, when the collector submits, then each line total equals `round(grams × snapshot_price / 1000)` and the booking total equals their sum.
- Given a missing material, then the RPC rejects with `INVALID_QUANTITY` and no partial write remains.

**F-11 Confirm**

- Given a `weighed` booking, when the customer confirms, then status is `completed`, `transactions` has exactly one row with `amount_paisa = final_total_paisa`, and a unique `receipt_no` exists.
- Given a second confirm, then it fails with `INVALID_STATE`.

**F-14 Security**

- Given customer B is signed in, when they query customer A's booking by id through REST, then zero rows are returned.
- Given `anon`, when they query any business table, then permission is denied.
- Given the audit script, then no `INSERT/UPDATE/DELETE` grants exist for `anon` or `authenticated`.

### 3.7 Non-goals

- Not a real payments product. Cash is recorded, not moved.
- Not a logistics product. No routing, ETA or live tracking.
- Not a marketplace for recyclers. No bulk offers in v1.
- Not a general admin/product-management console. The hidden in-app Admin Review console only approves/rejects/suspends/reactivates Kabariwalas with a mandatory reason and audit trail; prices and allowlists stay in SQL.
- Not a multi-tenant SaaS. One city focus for the demo.

## 4. Software requirements (SRS)

### 4.1 Functional requirements

| ID    | Requirement                                                         | Actor              | Validation / error                                                                            | Owner                      |
| ----- | ------------------------------------------------------------------- | ------------------ | --------------------------------------------------------------------------------------------- | -------------------------- |
| FR-01 | Sign up with full name, phone, email, password and role             | Visitor            | Name 2–80 chars; phone `^(\+92\|0)3[0-9]{9}$`; password ≥ 8; role ∈ {customer, collector}     | Sajid                      |
| FR-02 | Sign in with email + password                                       | User               | Invalid credentials → specific message                                                        | Sajid                      |
| FR-03 | Restore session on launch                                           | System             | If profile missing → recovery screen                                                          | Sajid                      |
| FR-04 | Collectors start as `pending` and cannot accept jobs                | System             | `COLLECTOR_NOT_ACTIVE`                                                                        | Sajid                      |
| FR-05 | View and edit own name, phone, city, area                           | User               | Same field rules; role/status immutable                                                       | Nouman                     |
| FR-06 | List active materials with current reference price                  | User               | Read-only; sorted by `sort_order`                                                             | Nouman                     |
| FR-07 | Filter materials by text and category                               | User               | Case-insensitive; no result → empty state                                                     | Nouman                     |
| FR-08 | Show price age ("updated 2 h ago")                                  | User               | Based on `price_updated_at`                                                                   | Nouman                     |
| FR-09 | Estimate value from quantities                                      | Customer           | 1–8 materials; 0.1–500 kg each; estimate labelled                                             | Nouman                     |
| FR-10 | Request a pickup with address, area, city, date, slot, notes, items | Customer           | Date today..+14 days; slot ∈ {morning, afternoon, evening}; address 10–160 chars; notes ≤ 300 | Nouman (UI) / Sajid (RPC)  |
| FR-11 | Snapshot current price per item at booking time                     | System             | No current price → `PRICE_MISSING`; nothing written                                           | Sajid                      |
| FR-12 | Compute estimated total in Postgres                                 | System             | `sum(round(grams × price / 1000))`                                                            | Sajid                      |
| FR-13 | List own bookings (customer)                                        | Customer           | RLS; newest first                                                                             | Nouman                     |
| FR-14 | List own jobs (collector)                                           | Collector          | RLS; active and weighed                                                                       | Hasnain                    |
| FR-15 | List open jobs without customer PII                                 | Collector          | Area, city, date, slot, kg, value only                                                        | Hasnain (UI) / Sajid (RPC) |
| FR-16 | Accept a job atomically                                             | Collector          | `BOOKING_ALREADY_TAKEN`; `COLLECTOR_NOT_ACTIVE`                                               | Hasnain (UI) / Sajid (RPC) |
| FR-17 | Start a job                                                         | Assigned collector | `accepted → in_progress`; else `INVALID_STATE`                                                | Hasnain                    |
| FR-18 | Submit actual grams per material                                    | Assigned collector | Exact material set; 0–500 kg per item                                                         | Hasnain (UI) / Sajid (RPC) |
| FR-19 | Compute final total from snapshots                                  | System             | Same rounding rule; return total                                                              | Sajid                      |
| FR-20 | Confirm and record cash payment                                     | Customer           | `weighed → completed`; idempotency guard                                                      | Sajid                      |
| FR-21 | Generate numbered receipt                                           | System             | `SKR-YYMMDD-####`, unique                                                                     | Sajid                      |
| FR-22 | View receipt                                                        | Both participants  | RLS; read-only                                                                                | Nouman                     |
| FR-23 | View earnings and completed jobs                                    | Collector          | Sum of own transactions                                                                       | Hasnain                    |
| FR-24 | Cancel a booking                                                    | Customer           | Only `requested`/`accepted`; `INVALID_STATE` otherwise                                        | Sajid                      |
| FR-25 | Realtime status updates                                             | Both               | Booking row change → refresh                                                                  | Sajid                      |
| FR-26 | Sign out                                                            | User               | Clears session, returns to login                                                              | Nouman                     |
| FR-27 | Show pending-approval screen                                        | Pending collector  | No shell access                                                                               | Sajid                      |
| FR-28 | Block suspended accounts                                            | Suspended user     | Support message; sign out available                                                           | Sajid                      |
| FR-29 | Verify no cross-user data access                                    | System             | RLS + audit script                                                                            | Sajid                      |
| FR-30 | Support light and dark themes                                       | System             | Both pass contrast checks                                                                     | All (own screens)          |

### 4.2 Non-functional requirements

| Category        | Requirement                                     | Target / verification                                                                          |
| --------------- | ----------------------------------------------- | ---------------------------------------------------------------------------------------------- |
| Performance     | Cold start to first frame on a mid-range device | ≤ 2.5 s                                                                                        |
| Performance     | Catalogue list scroll                           | 60 fps with 8–100 rows; `ListView.builder`                                                     |
| Performance     | Any RPC round trip on the demo network          | ≤ 1.5 s p95; loading state after 300 ms                                                        |
| Reliability     | No partial writes                               | Every multi-row mutation is one function call = one transaction                                |
| Reliability     | Duplicate submit                                | Buttons disabled while pending; DB guards idempotency                                          |
| Security        | Server-side authorisation                       | RLS on all tables; no write grants; definer functions check caller                             |
| Security        | Secret handling                                 | Publishable key only; audit `git log -p` before release                                        |
| Privacy         | Data minimisation                               | Name, phone, city, area only; no location, documents or photos                                 |
| Privacy         | Counterpart visibility                          | Phone only for active/completed paired bookings                                                |
| Usability       | Core loop completion by a first-time user       | ≤ 90 s with seeded data (manual test)                                                          |
| Usability       | Errors                                          | Cause + recovery, near the field or action                                                     |
| Accessibility   | Contrast                                        | Text ≥ 4.5:1; large text ≥ 3:1                                                                 |
| Accessibility   | Touch targets                                   | ≥ 48×48 dp                                                                                     |
| Accessibility   | Screen reader                                   | Every icon-only control has a label; status read as text                                       |
| Accessibility   | Text scaling                                    | Usable at 200% without clipping primary actions                                                |
| Maintainability | Layers                                          | No feature imports another feature's internals; no SQL in UI                                   |
| Maintainability | Static analysis                                 | `flutter analyze` zero issues                                                                  |
| Compatibility   | Android                                         | minSdk 24, target latest stable; portrait primary, landscape usable                            |
| Localisation    | Language                                        | English only; PKR and Asia/Karachi formatting                                                  |
| Offline         | Behaviour                                       | Read-only cached screens where Riverpod retains data; writes fail with retry; no offline queue |
| Cost            | Infrastructure                                  | Supabase Free; zero paid services                                                              |

### 4.3 Constraints and assumptions

**Constraints**

- Windows development machines; Android Studio + Flutter SDK; Android only.
- One shared Supabase project for all three students (`tvyfizasdwfexcgkixpd`). Concurrent schema changes are forbidden; only Sajid applies migrations.
- Free tier: projects may pause after inactivity; wake the project before a demo.
- No custom backend server. All server logic is Postgres + PostgREST + RLS.
- No SMTP provider. Email confirmation is disabled **for the course demo** (documented trade-off).

**Assumptions**

- Both demo accounts have network access during the demo.
- Collectors are approved manually by Sajid before the demo.
- Reference prices are seeded/managed by Sajid through SQL.
- Cash payment happens physically; the app records the confirmation.

### 4.4 Error taxonomy (client-visible)

| Code                            | Raised by          | User message (English)                                                | UI action           |
| ------------------------------- | ------------------ | --------------------------------------------------------------------- | ------------------- |
| `BOOKING_ALREADY_TAKEN`         | `accept_booking`   | "Another kabariwala accepted this pickup first."                      | Refresh list        |
| `INVALID_STATE`                 | transitions        | "This pickup has already moved on. Refresh to see the latest status." | Refresh             |
| `NOT_PARTICIPANT`               | RPCs               | "You don't have access to this pickup."                               | Back                |
| `COLLECTOR_NOT_ACTIVE`          | accept/start/weigh | "Your collector account is still pending approval."                   | Pending screen      |
| `PRICE_MISSING`                 | `create_booking`   | "A reference price is missing for one material. Try again later."     | Stay, edit          |
| `INVALID_QUANTITY`              | create/weigh       | "Check the weights. Each material needs a valid amount."              | Focus first invalid |
| `INVALID_SLOT` / `INVALID_DATE` | `create_booking`   | "Choose a pickup date within the next 14 days."                       | Focus date          |
| `PHONE_INVALID`                 | trigger / profile  | "Enter a valid Pakistani mobile number (03XX XXXXXXX)."               | Focus phone         |
| `23505` (unique violation)      | Postgres           | "That material is already in this pickup."                            | Remove duplicate    |
| `PGRST301` / JWT                | PostgREST          | "Your session expired. Please sign in again."                         | Sign out            |
| network/timeout                 | client             | "Can't reach SmartKabari. Check your internet and retry."             | Retry button        |
| `invalid_credentials`           | Auth               | "Email or password is incorrect."                                     | Stay                |
| `user_already_exists`           | Auth               | "An account with this email already exists."                          | Go to login         |

Unknown errors must **not** be shown raw. Log the technical detail in debug mode, show "Something went wrong. Please retry." in release.

---

## 5. System architecture

### 5.1 Context

```mermaid
flowchart LR
  C[Customer app<br/>Flutter] -->|HTTPS / JWT| S[Supabase]
  K[Collector app<br/>Flutter] -->|HTTPS / JWT| S
  S --- A[Auth]
  S --- P[(Postgres + RLS + RPC)]
  S --- R[Realtime]
  O[Operator] -->|SQL editor| P
```

There is no custom API server and no third-party paid service. The Flutter app talks directly to Supabase; **the database is the backend**.

### 5.2 Containers and components

```mermaid
flowchart TB
  subgraph App["Flutter app (single Android module)"]
    UI[Presentation<br/>screens + widgets]
    APP[Application<br/>Riverpod notifiers]
    DOM[Domain<br/>models, enums, repository interfaces]
    DATA[Data<br/>Supabase repositories]
    CORE[Core<br/>theme, router, formatting, widgets]
    UI --> APP --> DOM
    APP --> DATA
    DATA --> DOM
    UI --> CORE
    APP --> CORE
  end
  DATA -->|PostgREST select/rpc| SB[(Supabase Postgres)]
  DATA -->|Auth SDK| AU[Supabase Auth]
  DATA -->|Realtime channel| RT[Supabase Realtime]
```

### 5.3 Stack and rationale

| Choice             | Version policy                         | Why                                                                                      |
| ------------------ | -------------------------------------- | ---------------------------------------------------------------------------------------- |
| Flutter (Dart 3)   | Latest stable; commit `pubspec.lock`   | Required by the course; single codebase; strong widget testing                           |
| `supabase_flutter` | Pin `^2.18.x` (do **not** use 3.0 dev) | Official client; v2.18 supports `publishableKey`; stable callback Realtime API           |
| `flutter_riverpod` | Latest 2.x, no code generation         | Testable providers, explicit async states, no build_runner conflicts across three agents |
| `go_router`        | Latest stable                          | Declarative routes, role redirects, deep-link-ready                                      |
| `intl`             | Latest                                 | Date/number formatting; PKR                                                              |
| `phosphor_flutter` | Latest                                 | One vector icon family with consistent stroke; no emoji                                  |
| Postgres functions | Supabase-hosted                        | Money, state machine and authorisation cannot be bypassed                                |
| RLS                | Supabase-hosted                        | Defence in depth for every read                                                          |

**Explicitly rejected:** Firebase (different course iteration), client-side totals, code generation (`freezed`/`build_runner`) because three parallel agents would fight over generated files, a `profiles`-based admin role (privilege-escalation risk; replaced by a SQL-seeded `admin_users` allowlist with RPC-only writes and an audit log), Google Maps/live location (privacy + paid key), any AI API (cost + dependency).

### 5.4 Layering rules

Dependency direction is one-way:

```
presentation → application → domain ← data
                     ↓
                    core
```

| Layer                     | May import                                 | Must not                                                               |
| ------------------------- | ------------------------------------------ | ---------------------------------------------------------------------- |
| `features/*/presentation` | own application, `core`, `domain`          | another feature's presentation/application; `data`; `supabase_flutter` |
| `features/*/application`  | own repository interface, `domain`, `core` | `supabase_flutter`; Flutter widgets                                    |
| `domain`                  | Dart only                                  | Flutter, Supabase, other layers                                        |
| `data`                    | `domain`, `core`, `supabase_flutter`       | `presentation`                                                         |
| `core`                    | Flutter, Dart, theme/widgets               | `features`, `data`                                                     |

**Hard rules**

1. No feature calls `Supabase.instance` directly. Only `lib/data/supabase/*` may.
2. No SQL strings in Dart. Only RPC names and PostgREST select strings inside `lib/data/supabase/*`.
3. No `Booking` total is computed in the UI. Read `estimatedTotalPaisa`, `finalTotalPaisa`, `lineTotalPaisa`.
4. Shared widgets come from `lib/core/widgets/widgets.dart`; feature-specific widgets stay in the feature.
5. A feature never navigates with `Navigator.push`; use `context.go`/`context.push` with `AppRoutes`.

### 5.5 Repository structure and ownership

```text
SmartKabari/
├── android/                                  # generated; Sajid only
├── assets/fonts/                             # Sajid only
├── config/
│   ├── dev.example.json                      # committed (placeholders)
│   └── dev.json                              # git-ignored (real URL + publishable key)
├── docs/                                     # this documentation
├── prompts/                                  # agent prompts
├── lib/
│   ├── main.dart                             # Sajid
│   ├── app.dart                              # Sajid
│   ├── core/                                 # Sajid ONLY
│   │   ├── config/env.dart
│   │   ├── config/areas.dart
│   │   ├── config/slots.dart
│   │   ├── di/providers.dart
│   │   ├── error/app_failure.dart
│   │   ├── formatting/money.dart
│   │   ├── formatting/weight.dart
│   │   ├── formatting/dates.dart
│   │   ├── pricing/estimate.dart
│   │   ├── router/app_router.dart
│   │   ├── router/routes.dart
│   │   ├── theme/app_colors.dart
│   │   ├── theme/app_typography.dart
│   │   ├── theme/app_tokens.dart
│   │   ├── theme/app_theme.dart
│   │   ├── validators/validators.dart
│   │   └── widgets/…                         # see §8.4
│   ├── domain/                               # Sajid ONLY
│   │   ├── enums.dart
│   │   ├── models/…
│   │   ├── inputs/…
│   │   └── repositories/…
│   ├── data/
│   │   └── supabase/…                        # Sajid ONLY
│   └── features/
│       ├── auth/                             # Sajid
│       ├── shell/                            # Sajid
│       ├── home/                             # Sajid
│       ├── booking/                          # Sajid (customer detail + confirm)
│       ├── gallery/                          # Sajid (debug design gallery)
│       ├── catalog/                          # PART B — Nouman
│       ├── estimate/                         # PART B — Nouman
│       ├── request/                          # PART B — Nouman
│       ├── pickups/                          # PART B — Nouman
│       ├── profile/                          # PART B — Nouman
│       └── collector/                        # PART C — Hasnain
├── supabase/
│   ├── config.toml                           # Sajid
│   ├── migrations/                           # Sajid ONLY
│   ├── seed.sql                              # Sajid
│   └── tests/                                # Sajid
├── test/
│   ├── core/                                 # Sajid
│   ├── features/catalog|estimate|request|pickups|profile/   # Nouman
│   └── features/collector/                   # Hasnain
├── .github/workflows/ci.yml                  # Sajid
├── analysis_options.yaml                     # Sajid
├── pubspec.yaml                              # Sajid
└── README.md                                 # Sajid
```

### 5.6 State management and routing

- **Riverpod** providers are declared without code generation:
  - `supabaseClientProvider` (Sajid)
  - `authControllerProvider` (`AsyncNotifier<Profile?>`) (Sajid)
  - `currentProfileProvider` (Sajid)
  - four repository providers (Sajid)
- Feature controllers live in their own `application/` folder and depend only on repository interfaces. Example: `catalogControllerProvider = AsyncNotifierProvider<CatalogController, List<Material>>(CatalogController.new)`.
- **go_router** owns navigation. A single `GoRouter` with:
  - `StatefulShellRoute.indexedStack` for the customer and collector tab shells;
  - root-level routes for auth and focused flows (estimate, request, detail, weigh);
  - `redirect` based on session + profile role + account status;
  - `refreshListenable` fed by the Supabase auth stream.
- Deep-link-ready paths are listed in §8.6. Bottom navigation is custom (`LedgerTabBar`), not `NavigationBar`.

### 5.7 Key flows

**Create booking**

```mermaid
sequenceDiagram
  participant U as Customer UI
  participant R as SupabaseBookingRepository
  participant P as Postgres
  U->>R: createBooking(input)
  R->>P: rpc('create_booking', params)
  P->>P: lock nothing; read latest prices; validate
  P-->>R: booking uuid or error
  R-->>U: id
  U->>R: fetchBooking(id)
  R-->>U: Booking with items + snapshot
```

**Atomic accept (race)**

```mermaid
sequenceDiagram
  participant K1 as Collector A
  participant K2 as Collector B
  participant P as Postgres
  K1->>P: accept_booking(id)
  K2->>P: accept_booking(id)
  P->>P: UPDATE … WHERE status='requested' AND collector_id IS NULL
  P-->>K1: success (1 row)
  P-->>K2: BOOKING_ALREADY_TAKEN (0 rows)
```

The statement is a single conditional `UPDATE`; the row lock is held by the first transaction. No read-then-write window exists.

**Weigh and confirm**

```mermaid
sequenceDiagram
  participant K as Collector UI
  participant C as Customer UI
  participant P as Postgres
  K->>P: submit_weights(id, [{material_id, grams}])
  P->>P: verify caller + state + exact item set
  P->>P: line_total = round(grams × snapshot / 1000)
  P-->>K: final_total_paisa
  Note over C,P: Realtime booking UPDATE arrives
  C->>P: confirm_booking(id)
  P->>P: status='completed'; insert transaction
  P-->>C: ok
```

### 5.8 Security architecture

Three trust boundaries:

1. **Device** — untrusted. Anything it sends can be forged, replayed or omitted.
2. **PostgREST + RLS** — read boundary. The client can only `SELECT`; policies decide rows and columns.
3. **Postgres functions** — write boundary. Every function is `SECURITY DEFINER`, sets `search_path = ''`, re-derives `auth.uid()`, and re-checks role, ownership and state.

Controls:

| Threat                                      | Control                                               |
| ------------------------------------------- | ----------------------------------------------------- |
| Editing a total in the request              | Totals computed server-side; client values ignored    |
| Reading someone else's booking              | RLS `customer_id`/`collector_id` = `auth.uid()`       |
| Browsing customer identities                | Open jobs RPC returns no PII                          |
| Self-granting admin                         | No admin profile role; `admin_users` is SQL-seeded with no client write grant; review RPCs re-check `is_admin()`, block self-action and append to the audit log |
| Replaying an accept                         | Conditional update + state guard                      |
| Calling a function directly with forged ids | Function verifies participation and state             |
| Writing tables directly                     | No insert/update/delete grants                        |
| Reading all prices/rows without login       | No `anon` grants                                      |
| Leaking secrets                             | Publishable key only; `.gitignore`; pre-release audit |

### 5.9 Configuration

| Key                        | Where                                                    | Notes                                                                              |
| -------------------------- | -------------------------------------------------------- | ---------------------------------------------------------------------------------- |
| `SUPABASE_URL`             | `config/dev.json`, passed with `--dart-define-from-file` | `https://tvyfizasdwfexcgkixpd.supabase.co`                                         |
| `SUPABASE_PUBLISHABLE_KEY` | same                                                     | Dashboard → Project Settings → API Keys. Public by design, but still not hardcoded |
| `USE_DARK_THEME`           | optional debug flag                                      | Defaults to system                                                                 |

`Env` reads `String.fromEnvironment` and shows a **configuration error screen** with instructions when either value is empty. No silent fallback to a demo project.

### 5.10 Offline and failure behaviour

- Reads that already rendered stay visible while a refresh fails; a banner says "Showing last loaded data".
- Writes (create/accept/start/weigh/confirm/cancel) **never** queue offline. The button shows an error and a retry.
- A dropped Realtime socket is not an error state; the screen still refreshes on pull-to-refresh and on resume.
- No simulated GPS, no simulated backend.

---

## 6. Data model

### 6.1 Conventions

| Concern   | Rule                                                                                                   |
| --------- | ------------------------------------------------------------------------------------------------------ |
| Money     | Integer **paisa** (`1 PKR = 100 paisa`) in `bigint`/`integer` columns ending `_paisa`. Never `double`. |
| Weight    | Integer **grams** in columns ending `_grams`. Never `double`.                                          |
| Rounding  | `round(grams × price_per_kg_paisa / 1000)` = integer `(grams * price + 500) / 1000`                    |
| Dates     | `pickup_date` is a **calendar date** (`date`), never converted to UTC. Timestamps are `timestamptz`.   |
| Naming    | `snake_case`, plural tables, `_at` for timestamps, `is_` for booleans                                  |
| Keys      | `uuid` primary keys (`gen_random_uuid()`), except append-only price rows (`bigint identity`)           |
| Enums     | Postgres enums for roles and statuses                                                                  |
| Ownership | Every business row carries `customer_id` and/or `collector_id` referencing `profiles`                  |
| Deletion  | No hard deletes from the app. Cancellation is a status.                                                |

### 6.2 Entity relationship diagram

```mermaid
erDiagram
  PROFILES ||--o{ BOOKINGS : "customer_id"
  PROFILES ||--o{ BOOKINGS : "collector_id"
  BOOKINGS ||--|{ BOOKING_ITEMS : contains
  MATERIALS ||--o{ BOOKING_ITEMS : "referenced by"
  MATERIALS ||--o{ MATERIAL_PRICES : "priced by"
  BOOKINGS ||--o| TRANSACTIONS : "settled by"
  PROFILES ||--o{ TRANSACTIONS : "customer/collector"

  PROFILES { uuid id PK; user_role role; text full_name; text phone; text city; text area; account_status account_status; timestamptz created_at }
  MATERIALS { uuid id PK; text slug; text name; text category; bool is_active; int sort_order }
  MATERIAL_PRICES { bigint id PK; uuid material_id FK; int price_per_kg_paisa; timestamptz effective_from }
  BOOKINGS { uuid id PK; text slip_no; uuid customer_id FK; uuid collector_id FK; booking_status status; text area; date pickup_date; text slot; bigint estimated_total_paisa; bigint final_total_paisa }
  BOOKING_ITEMS { uuid id PK; uuid booking_id FK; uuid material_id FK; int estimated_grams; int actual_grams; int price_per_kg_paisa; bigint line_total_paisa }
  TRANSACTIONS { uuid id PK; uuid booking_id FK; bigint amount_paisa; text receipt_no; timestamptz paid_at }
```

### 6.3 Enums

```sql
create type public.user_role      as enum ('customer', 'collector');
create type public.account_status as enum ('pending', 'active', 'suspended');
create type public.booking_status as enum (
  'requested', 'accepted', 'in_progress', 'weighed', 'completed', 'cancelled'
);
```

`slot` is a checked text column (`'morning' | 'afternoon' | 'evening'`) rather than an enum, to keep display labels in Dart.

### 6.4 Tables

**profiles**

| Column                     | Type             | Constraints                                        |
| -------------------------- | ---------------- | -------------------------------------------------- |
| `id`                       | uuid             | PK, FK → `auth.users(id)` on delete cascade        |
| `role`                     | `user_role`      | not null, default `customer`                       |
| `full_name`                | text             | not null, 2–80 chars                               |
| `phone`                    | text             | not null, `^(\+92\|0)3[0-9]{9}$`                   |
| `city`                     | text             | not null, default `Islamabad`                      |
| `area`                     | text             | nullable, max 40                                   |
| `account_status`           | `account_status` | not null; customers `active`, collectors `pending` |
| `created_at`, `updated_at` | timestamptz      | not null, default `now()`                          |

**materials**

| Column        | Type    | Constraints                                      |
| ------------- | ------- | ------------------------------------------------ |
| `id`          | uuid    | PK                                               |
| `slug`        | text    | unique, not null                                 |
| `name`        | text    | not null                                         |
| `category`    | text    | check in `paper, plastic, metal, glass, e_waste` |
| `description` | text    | nullable                                         |
| `is_active`   | boolean | default true                                     |
| `sort_order`  | integer | default 0                                        |

**material_prices** (append-only history)

| Column               | Type        | Constraints                                    |
| -------------------- | ----------- | ---------------------------------------------- |
| `id`                 | bigint      | identity PK                                    |
| `material_id`        | uuid        | FK → materials, cascade                        |
| `price_per_kg_paisa` | integer     | 100 … 100,000,000 (Rs 1 … Rs 1,000,000 per kg) |
| `effective_from`     | timestamptz | default `now()`                                |
| `created_by`         | uuid        | nullable FK → auth.users                       |
| `created_at`         | timestamptz | default `now()`                                |

Current price = the row with the greatest `effective_from <= now()` for that material. A future-dated row is ignored until it becomes effective.

**bookings**

| Column                                                                    | Type                                                  | Constraints                                         |
| ------------------------------------------------------------------------- | ----------------------------------------------------- | --------------------------------------------------- |
| `id`                                                                      | uuid                                                  | PK                                                  |
| `slip_no`                                                                 | text                                                  | unique, default `next_slip_no()` (`SK-YYMMDD-####`) |
| `customer_id`                                                             | uuid                                                  | FK → profiles, not null                             |
| `collector_id`                                                            | uuid                                                  | FK → profiles, nullable                             |
| `status`                                                                  | `booking_status`                                      | not null, default `requested`                       |
| `address_line`                                                            | text                                                  | 10–160 chars                                        |
| `area`                                                                    | text                                                  | not null, 2–40                                      |
| `city`                                                                    | text                                                  | not null, default `Islamabad`                       |
| `pickup_date`                                                             | date                                                  | not null, within today..+14 days at creation        |
| `slot`                                                                    | text                                                  | check in `morning, afternoon, evening`              |
| `notes`                                                                   | text                                                  | nullable, ≤ 300                                     |
| `estimated_total_paisa`                                                   | bigint                                                | not null, ≥ 0                                       |
| `final_total_paisa`                                                       | bigint                                                | nullable, ≥ 0                                       |
| `accepted_at`, `started_at`, `weighed_at`, `completed_at`, `cancelled_at` | timestamptz                                           | nullable                                            |
| `created_at`, `updated_at`                                                | timestamptz                                           | not null                                            |
| check                                                                     | `collector_id is null or collector_id <> customer_id` |                                                     |

**booking_items**

| Column               | Type                          | Constraints            |
| -------------------- | ----------------------------- | ---------------------- |
| `id`                 | uuid                          | PK                     |
| `booking_id`         | uuid                          | FK → bookings, cascade |
| `material_id`        | uuid                          | FK → materials         |
| `estimated_grams`    | integer                       | 100 … 500,000          |
| `actual_grams`       | integer                       | nullable, 0 … 500,000  |
| `price_per_kg_paisa` | integer                       | not null (snapshot)    |
| `line_total_paisa`   | bigint                        | nullable until weighed |
| unique               | (`booking_id`, `material_id`) |                        |

**transactions**

| Column                        | Type        | Constraints                                             |
| ----------------------------- | ----------- | ------------------------------------------------------- |
| `id`                          | uuid        | PK                                                      |
| `booking_id`                  | uuid        | unique, FK → bookings                                   |
| `customer_id`, `collector_id` | uuid        | FK → profiles, not null                                 |
| `amount_paisa`                | bigint      | ≥ 0                                                     |
| `method`                      | text        | default `cash`, check `cash`                            |
| `receipt_no`                  | text        | unique, default `next_receipt_no()` (`SKR-YYMMDD-####`) |
| `paid_at`                     | timestamptz | default `now()`                                         |

### 6.5 Indexes

```sql
create index bookings_customer_idx on public.bookings (customer_id, created_at desc);
create index bookings_collector_idx on public.bookings (collector_id, status);
create index bookings_open_idx on public.bookings (pickup_date, created_at desc)
  where status = 'requested';
create index booking_items_booking_idx on public.booking_items (booking_id);
create index material_prices_latest_idx on public.material_prices (material_id, effective_from desc);
create index transactions_collector_idx on public.transactions (collector_id, paid_at desc);
```

### 6.6 Views

`material_current_prices` — `security_invoker = true`, one row per active material with the current price. This is the only read model the catalogue needs; it avoids duplicating "latest price" logic in Dart.

```sql
create view public.material_current_prices
with (security_invoker = true) as
select distinct on (m.id)
  m.id as material_id, m.slug, m.name, m.category, m.description,
  m.sort_order, p.price_per_kg_paisa, p.effective_from as price_updated_at
from public.materials m
join public.material_prices p
  on p.material_id = m.id and p.effective_from <= now()
where m.is_active
order by m.id, p.effective_from desc;
```

### 6.7 Server functions

All are `security definer`, `set search_path = ''`, fully-qualified names, and `raise exception '<CODE>' using errcode = 'P0001'` for business errors. `anon` gets no execute.

| Function                                                                                        | Caller                  | Returns | Semantics                                                                                                                                 |
| ----------------------------------------------------------------------------------------------- | ----------------------- | ------- | ----------------------------------------------------------------------------------------------------------------------------------------- |
| `handle_new_user()`                                                                             | trigger on `auth.users` | trigger | Creates profile; forces collector to `pending`; validates phone; role defaults to customer                                                |
| `create_booking(p_address_line, p_area, p_city, p_pickup_date, p_slot, p_notes, p_items jsonb)` | customer                | uuid    | Verifies active customer; 1–8 unique items; latest price per material; snapshots price; computes estimated total; inserts booking + items |
| `accept_booking(p_booking_id)`                                                                  | collector               | void    | Verifies active collector; conditional update from `requested` with null collector; otherwise `BOOKING_ALREADY_TAKEN`                     |
| `start_booking(p_booking_id)`                                                                   | assigned collector      | void    | `accepted → in_progress`; sets `started_at`                                                                                               |
| `submit_weights(p_booking_id, p_items jsonb)`                                                   | assigned collector      | bigint  | `in_progress` only; exact item set; updates actual grams; computes line totals and final total; `weighed`                                 |
| `confirm_booking(p_booking_id)`                                                                 | customer                | void    | `weighed` only; sets `completed`; inserts one transaction with final total and receipt number                                             |
| `cancel_booking(p_booking_id)`                                                                  | customer                | void    | Only `requested`/`accepted`; sets `cancelled_at`                                                                                          |
| `update_my_profile(p_full_name, p_phone, p_city, p_area)`                                       | any authenticated       | void    | Updates only these four columns                                                                                                           |
| `list_open_jobs()`                                                                              | active collector        | table   | Requested jobs; no identity/address; area, city, date, slot, kg, estimate, item count                                                     |
| `get_open_job(p_booking_id)`                                                                    | active collector        | jsonb   | One row of the same shape, or `null` if unavailable                                                                                       |

**Critical semantics**

_Price snapshot._ `create_booking` reads `material_current_prices` at call time and writes `price_per_kg_paisa` into each `booking_items` row. Later price changes never alter an existing booking. The receipt shows "Price locked at booking".

_Final total._ `submit_weights` ignores any total sent by the client; it only accepts `{material_id, grams}` pairs. It locks the booking row (`for update`), verifies the caller is the assigned collector, verifies status, verifies the submitted material-id set equals the booking's item set (no additions, no omissions), updates grams, computes:

```
line_total_paisa = (actual_grams * price_per_kg_paisa + 500) / 1000   -- integer math
final_total_paisa = sum(line_total_paisa)
```

then sets `status = 'weighed'`, `weighed_at = now()`.

_Confirm._ `confirm_booking` locks the booking, verifies `status = 'weighed'` and caller is the customer, sets `completed`, and inserts `transactions (booking_id, customer_id, collector_id, amount_paisa = final_total_paisa)`. The unique `booking_id` guarantees one transaction even under a double tap; the state guard returns `INVALID_STATE` on the second call.

_Accept race._ Single statement:

```sql
update public.bookings
   set collector_id = v_uid, status = 'accepted',
       accepted_at = now(), updated_at = now()
 where id = p_booking_id
   and status = 'requested'
   and collector_id is null
returning id into v_id;
if v_id is null then
  raise exception 'BOOKING_ALREADY_TAKEN' using errcode = 'P0001';
end if;
```

_No partial writes._ Each function invocation is one transaction. If any validation raises, all inserts/updates in that call roll back.

### 6.8 Booking state machine

```mermaid
stateDiagram-v2
  [*] --> requested: create_booking
  requested --> accepted: accept_booking (collector)
  requested --> cancelled: cancel_booking (customer)
  accepted --> in_progress: start_booking (collector)
  accepted --> cancelled: cancel_booking (customer)
  in_progress --> weighed: submit_weights (collector)
  weighed --> completed: confirm_booking (customer)
  completed --> [*]
  cancelled --> [*]
```

| From          | To            | Actor              | Guard                                   |
| ------------- | ------------- | ------------------ | --------------------------------------- |
| —             | `requested`   | Customer           | Active account, valid input             |
| `requested`   | `accepted`    | Active collector   | `collector_id is null`, not own booking |
| `requested`   | `cancelled`   | Owner customer     | —                                       |
| `accepted`    | `cancelled`   | Owner customer     | —                                       |
| `accepted`    | `in_progress` | Assigned collector | —                                       |
| `in_progress` | `weighed`     | Assigned collector | Exact item set, valid grams             |
| `weighed`     | `completed`   | Owner customer     | Final total exists                      |
| any other     | —             | —                  | `INVALID_STATE`                         |

`completed` and `cancelled` are terminal. There is no un-cancel and no re-open; a new request is a new booking.

### 6.9 RLS policy matrix

`auth.uid()` is wrapped as `(select auth.uid())` for plan stability.

| Table                            | SELECT                                                                                              | INSERT | UPDATE | DELETE |
| -------------------------------- | --------------------------------------------------------------------------------------------------- | ------ | ------ | ------ |
| `profiles`                       | own row **or** counterpart in a paired booking with status `accepted/in_progress/weighed/completed` | ✗      | ✗      | ✗      |
| `materials`                      | authenticated                                                                                       | ✗      | ✗      | ✗      |
| `material_prices`                | authenticated                                                                                       | ✗      | ✗      | ✗      |
| `material_current_prices` (view) | authenticated                                                                                       | —      | —      | —      |
| `bookings`                       | `customer_id = uid OR collector_id = uid`                                                           | ✗      | ✗      | ✗      |
| `booking_items`                  | parent booking visible                                                                              | ✗      | ✗      | ✗      |
| `transactions`                   | `customer_id = uid OR collector_id = uid`                                                           | ✗      | ✗      | ✗      |

Open jobs are **not** readable through the `bookings` table by collectors; they are served by `list_open_jobs()` which returns a reduced projection. This is deliberate: the raw row contains the street address and customer id.

### 6.10 Grants model

```sql
revoke all on all tables in schema public from anon, authenticated;
grant select on public.profiles, public.materials, public.material_prices,
  public.material_current_prices, public.bookings, public.booking_items,
  public.transactions to authenticated;
-- no anon grants; no insert/update/delete grants
```

Function grants: `revoke all ... from public, anon; grant execute ... to authenticated;` individually per function. `handle_new_user` is owned by the trigger and not executable by clients.

### 6.11 Migrations

Only Sajid edits `supabase/migrations/`. Files are applied in filename order and are **immutable after merge** (fix forward with a new migration).

| File                                 | Contents                                                      |
| ------------------------------------ | ------------------------------------------------------------- |
| `0001_extensions_and_enums.sql`      | `pgcrypto` (if needed), enums                                 |
| `0002_profiles_and_auth_trigger.sql` | profiles, updated_at trigger, handle_new_user trigger         |
| `0003_materials_and_prices.sql`      | materials, material_prices, current-price view                |
| `0004_bookings_and_transactions.sql` | bookings, booking_items, transactions, slip/receipt sequences |
| `0005_functions_booking_flow.sql`    | create/accept/start/weigh/confirm/cancel                      |
| `0006_functions_read_models.sql`     | list_open_jobs, get_open_job, update_my_profile               |
| `0007_rls_and_grants.sql`            | enable RLS, policies, revoke/grant                            |
| `0008_realtime.sql`                  | add bookings to `supabase_realtime` publication               |
| `0009_part_a_hardening.sql`          | fix-forward: open-job detail RPC, state-machine checks, profile policy |
| `0010_catalogue_alignment.sql`       | align an existing database with the Part A Step 7 catalogue   |
| `0011_fix_list_open_jobs.sql`        | fix `list_open_jobs` OUT-parameter name collision             |
| `0012_admin_review_and_verification.sql` | Phase 0: `admin_users`, review metadata, audit log, admin RPCs, profile Realtime |
| `0013_platform_enablers.sql`         | Phases 1–5: saved addresses, notifications + triggers, support requests, account deletion, notification Realtime |
| `seed.sql`                           | 8 materials + current prices (no auth users)                  |

### 6.12 Seed data

| Material              | Category | Price (PKR/kg) | Paisa/kg |
| --------------------- | -------- | -------------- | -------- |
| Newspaper             | paper    | 30             | 3,000    |
| Cardboard             | paper    | 22             | 2,200    |
| Plastic bottles (PET) | plastic  | 60             | 6,000    |
| Hard plastic          | plastic  | 45             | 4,500    |
| Aluminium             | metal    | 320            | 32,000   |
| Copper                | metal    | 850            | 85,000   |
| Iron / steel          | metal    | 90             | 9,000    |
| Glass bottles         | glass    | 15             | 1,500    |

Prices are plausible demo values, not a market feed. The UI labels them "Reference price". Seed does **not** create auth users or bookings; those come from real sign-ups.

### 6.13 Security audit queries

Run after every migration on the demo project:

```sql
-- 1. RLS must be true on every table
select tablename, rowsecurity
from pg_tables
where schemaname = 'public'
order by tablename;

-- 2. Only SELECT grants for client roles
select grantee, table_name,
       string_agg(privilege_type, ', ' order by privilege_type) as privileges
from information_schema.role_table_grants
where table_schema = 'public'
  and grantee in ('anon', 'authenticated')
group by grantee, table_name
order by table_name;

-- 3. No anon function execution
select routine_name, grantee, privilege_type
from information_schema.role_routine_grants
where routine_schema = 'public'
  and grantee = 'anon';
```

Expected: every table `rowsecurity = true`; privileges contain only `SELECT`; the anon function query returns no rows.

### 6.14 Money, weight and rounding

- All arithmetic uses Dart `int` (64-bit) and Postgres `integer`/`bigint`. No `double` for money.
- Display: `Rs 1,240` when paisa is zero, otherwise `Rs 1,240.50`. Grouping with commas, no decimals on whole rupees.
- Weight input accepts kilograms with up to three decimals; converts with `(kg * 1000).round()`.
- Weight display: `9.6 kg`, `17 kg` (drop trailing `.0`), `0.5 kg`.
- Rounding is half-up via `+ 500` integer division. This rule is implemented once in SQL and once in Dart (`EstimateCalculator`) and covered by tests with the same cases.

### 6.15 Privacy and retention

- `profiles` stores no address; the street address lives on the booking and is visible only to its customer and assigned collector.
- Phone numbers are never returned by `list_open_jobs`/`get_open_job`.
- No analytics SDK, no crash reporter, no ad SDK.
- Completed/cancelled bookings are retained for history. There is no automatic deletion in v1; document this in the report.
- Sign-out removes the local session; it does not delete data.

## 7. API contracts

### 7.1 Rules

- **Reads** use PostgREST `select` through `lib/data/supabase/` only.
- **Writes** use `rpc` only. No `.insert()`, `.update()`, `.delete()` anywhere in the app.
- Every RPC returns either data or a business error code (§4.4). The repository maps technical errors to `AppFailure`.
- The client never sends a total, price, role, status, `collector_id` or timestamp that the server should own. The only fields sent are user intent: address, area, city, date, slot, notes, material ids, grams.

### 7.2 RPC summary

| RPC                 | Params                                                                    | Returns                      | Allowed caller     | Errors                                                                           |
| ------------------- | ------------------------------------------------------------------------- | ---------------------------- | ------------------ | -------------------------------------------------------------------------------- |
| `create_booking`    | `p_address_line, p_area, p_city, p_pickup_date, p_slot, p_notes, p_items` | `uuid`                       | active customer    | `PRICE_MISSING`, `INVALID_QUANTITY`, `INVALID_DATE`, `INVALID_SLOT`, `FORBIDDEN` |
| `accept_booking`    | `p_booking_id`                                                            | `void`                       | active collector   | `BOOKING_ALREADY_TAKEN`, `COLLECTOR_NOT_ACTIVE`, `NOT_PARTICIPANT`               |
| `start_booking`     | `p_booking_id`                                                            | `void`                       | assigned collector | `INVALID_STATE`, `NOT_PARTICIPANT`                                               |
| `submit_weights`    | `p_booking_id, p_items`                                                   | `bigint` (final total paisa) | assigned collector | `INVALID_STATE`, `INVALID_QUANTITY`, `NOT_PARTICIPANT`                           |
| `confirm_booking`   | `p_booking_id`                                                            | `void`                       | owner customer     | `INVALID_STATE`, `NOT_PARTICIPANT`                                               |
| `cancel_booking`    | `p_booking_id`                                                            | `void`                       | owner customer     | `INVALID_STATE`, `NOT_PARTICIPANT`                                               |
| `update_my_profile` | `p_full_name, p_phone, p_city, p_area`                                    | `void`                       | authenticated      | `PHONE_INVALID`                                                                  |
| `list_open_jobs`    | —                                                                         | table                        | active collector   | `COLLECTOR_NOT_ACTIVE`                                                           |
| `get_open_job`      | `p_booking_id`                                                            | `jsonb` or null              | active collector   | `COLLECTOR_NOT_ACTIVE`                                                           |

`p_items` shape:

```json
[
  { "material_id": "0b0c…", "grams": 10000 },
  { "material_id": "1d2e…", "grams": 5000 }
]
```

For `submit_weights`, `grams` may be `0` (material not handed over) but the key must be present for every booked material.

### 7.3 Critical contracts

**create_booking**

```sql
create function public.create_booking(
  p_address_line text,
  p_area text,
  p_city text,
  p_pickup_date date,
  p_slot text,
  p_notes text,
  p_items jsonb
) returns uuid
language plpgsql security definer set search_path = ''
```

Validation order: caller is an active customer → address 10–160 → area 2–40 → date today..+14 → slot in list → notes ≤ 300 → items 1..8, unique ids, 100..500000 grams each → every material active and priced. Then insert booking (estimated total initially 0), insert items with the snapshot, update booking total. Return id.

**submit_weights**

Input must be an array with exactly the booking's material ids. Duplicate ids reject. `0 ≤ grams ≤ 500000`. The function never reads a client-side amount.

**confirm_booking**

Locks the row (`for update`), requires `status = 'weighed'` and `final_total_paisa is not null`, then:

```sql
update public.bookings
   set status = 'completed', completed_at = now(), updated_at = now()
 where id = p_booking_id;

insert into public.transactions
  (booking_id, customer_id, collector_id, amount_paisa, method)
values
  (v_booking.id, v_booking.customer_id, v_booking.collector_id,
   v_booking.final_total_paisa, 'cash');
```

`transactions.booking_id` is unique, so even a concurrent double call cannot create two rows; the second call fails the state check first.

**list_open_jobs**

```sql
returns table (
  id uuid, slip_no text, area text, city text, pickup_date date, slot text,
  item_count integer, total_grams integer,
  estimated_total_paisa bigint, created_at timestamptz
)
```

Filters: `status = 'requested'`, `collector_id is null`, `customer_id <> uid`, ordered by `created_at desc`. No address, notes, customer id or phone.

### 7.4 Read queries (exact projections)

**Catalogue**

```dart
supabase
    .from('material_current_prices')
    .select('material_id, slug, name, category, description, sort_order, price_per_kg_paisa, price_updated_at')
    .order('sort_order');
```

**Customer bookings with items**

```dart
supabase
    .from('bookings')
    .select('''
      id, slip_no, customer_id, collector_id, status, address_line, area, city,
      pickup_date, slot, notes, estimated_total_paisa, final_total_paisa,
      accepted_at, started_at, weighed_at, completed_at, cancelled_at, created_at,
      collector:profiles!bookings_collector_id_fkey(full_name, phone),
      customer:profiles!bookings_customer_id_fkey(full_name, phone),
      booking_items(id, material_id, estimated_grams, actual_grams,
        price_per_kg_paisa, line_total_paisa, materials(name, category))
    ''')
    .eq('customer_id', uid)
    .order('created_at', ascending: false);
```

**Collector active jobs**: same select, `.eq('collector_id', uid)`, status filter client-side.

**Receipt**

```dart
supabase
    .from('transactions')
    .select('id, booking_id, amount_paisa, method, receipt_no, paid_at')
    .eq('booking_id', bookingId)
    .single();
```

**My profile**

```dart
supabase.from('profiles').select().eq('id', uid).single();
```

### 7.5 Realtime

Enable the `bookings` table in the `supabase_realtime` publication. `watchBooking(id)` uses:

```dart
supabase
    .from('bookings')
    .stream(primaryKey: ['id'])
    .eq('id', bookingId)
    .map((rows) => rows.single)
```

The stream respects RLS. Bookings list screens may use `stream(primaryKey: ['id']).eq('customer_id', uid)`; if the socket drops, the last value remains and pull-to-refresh refetches. Do not build a custom WebSocket layer.

### 7.6 Domain repository interfaces (contract — do not change without Sajid)

```dart
// lib/domain/repositories/catalog_repository.dart
abstract interface class CatalogRepository {
  Future<List<Material>> fetchMaterials();
  Future<Material> fetchMaterial(String materialId);
}

// lib/domain/repositories/customer_booking_repository.dart
abstract interface class CustomerBookingRepository {
  Future<String> createBooking(CreateBookingInput input);
  Future<List<Booking>> fetchMyBookings();
  Future<Booking> fetchBooking(String bookingId);
  Stream<Booking> watchBooking(String bookingId);
  Future<void> cancelBooking(String bookingId);
  Future<void> confirmBooking(String bookingId);
  Future<Receipt> fetchReceipt(String bookingId);
}

// lib/domain/repositories/collector_repository.dart
abstract interface class CollectorRepository {
  Future<List<OpenJob>> fetchOpenJobs();
  Future<OpenJob?> fetchOpenJob(String bookingId);
  Future<List<Booking>> fetchMyCollectorJobs();
  Future<void> acceptBooking(String bookingId);
  Future<void> startBooking(String bookingId);
  Future<int> submitWeights(String bookingId, Map<String, int> gramsByMaterialId);
  Future<CollectorEarnings> fetchMyEarnings();
}

// lib/domain/repositories/profile_repository.dart
abstract interface class ProfileRepository {
  Future<Profile> fetchMyProfile();
  Future<Profile> updateMyProfile({
    required String fullName,
    required String phone,
    required String city,
    String? area,
  });
  Stream<Profile?> watchMyProfile();
  Future<void> signOut();
}
```

Providers (Sajid, `lib/core/di/providers.dart`):

```dart
final catalogRepositoryProvider = Provider<CatalogRepository>((ref) => throw UnimplementedError());
final customerBookingRepositoryProvider = Provider<CustomerBookingRepository>((ref) => throw UnimplementedError());
final collectorRepositoryProvider = Provider<CollectorRepository>((ref) => throw UnimplementedError());
final profileRepositoryProvider = Provider<ProfileRepository>((ref) => throw UnimplementedError());
```

They are overridden in `main.dart` with Supabase implementations and in tests with fakes. Feature code reads the provider; it never constructs a repository.

### 7.7 Models (field contract)

| Model                | Fields (Dart)                                                                                                                                                                                                                                                                   |
| -------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `Profile`            | `id, role, fullName, phone, city, area, accountStatus`                                                                                                                                                                                                                          |
| `Material`           | `id, slug, name, category, description, pricePerKgPaisa, priceUpdatedAt`                                                                                                                                                                                                        |
| `Booking`            | `id, slipNo, customerId, collectorId, status, addressLine, area, city, pickupDate, slot, notes, estimatedTotalPaisa, finalTotalPaisa, acceptedAt, startedAt, weighedAt, completedAt, cancelledAt, createdAt, items, collectorName, collectorPhone, customerName, customerPhone` |
| `BookingItem`        | `id, materialId, materialName, materialCategory, estimatedGrams, actualGrams, pricePerKgPaisa, lineTotalPaisa`                                                                                                                                                                  |
| `OpenJob`            | `id, slipNo, area, city, pickupDate, slot, itemCount, totalGrams, estimatedTotalPaisa, createdAt`                                                                                                                                                                               |
| `Receipt`            | `id, bookingId, slipNo, receiptNo, amountPaisa, method, paidAt`                                                                                                                                                                                                                 |
| `EarningEntry`       | `bookingId, slipNo, amountPaisa, paidAt`                                                                                                                                                                                                                                        |
| `CollectorEarnings`  | `totalPaisa, jobsCount, entries`                                                                                                                                                                                                                                                |
| `CreateBookingInput` | `addressLine, area, city, pickupDate, slot, notes, items`                                                                                                                                                                                                                       |
| `BookingItemInput`   | `materialId, grams`                                                                                                                                                                                                                                                             |

All models are immutable classes with `const` constructors, `factory fromMap(Map<String, dynamic>)`, and value equality where used in tests. No code generation.

### 7.8 Failure mapping

`AppFailure` has `code`, `message`, `isRetryable`. The Supabase repositories catch `PostgrestException`, `AuthException`, `SocketException`/timeouts and throw `AppFailure`. Mapping table is §4.4. UI never shows `error.toString()`.

---

## 8. UI/UX specification

### 8.1 Design concept — "Kraft Ledger"

The interface should feel like a **carefully kept paper ledger in a scrap shop**: warm paper, dark ink, a single moss-green action colour, ochre stamps, mono numerals, hairline rules, perforated receipts. It must look like a designed product, not a template.

**The five signature elements**

1. **Paper ground.** `#F7F2E8` background with a barely visible grain (procedural painter, 3–4% ink dots). Cards are `#FFFDF7` with a 1 px `#D8CEBB` rule, no soft shadow.
2. **Ledger rows.** Label left, mono value right, hairline divider. Used for prices, booking items, totals, earnings.
3. **Weigh slip.** A receipt-shaped card with a dotted perforation line, `SLIP NO` in mono, item table, double rule above the total.
4. **Rubber stamps.** Status chips rendered as slightly rotated (`-2°`) outlined stamps in mono uppercase: `REQUESTED`, `ACCEPTED`, `IN PROGRESS`, `WEIGHED`, `COMPLETED`, `CANCELLED`. Always include a small icon and text, never colour alone.
5. **Tactile primary button.** Moss fill, 1 px ink border, 2 px hard offset ink shadow; on press it translates 2 px and the shadow collapses. 180 ms.

**Typography** is a deliberate triple stack: **Fraunces** (display/titles/hero totals), **Inter Tight** (UI/body), **IBM Plex Mono** (labels, status, weights, money rows). No fourth family.

**Anti-slop rules (enforced in review)**

| Banned                                                 | Required instead                                         |
| ------------------------------------------------------ | -------------------------------------------------------- |
| Purple/blue gradients, glassmorphism                   | Flat paper surfaces, one moss accent                     |
| Emoji as icons                                         | Phosphor vector icons, 24 dp, one weight                 |
| Default Material 3 purple theme                        | `AppTheme` with the tokens below                         |
| Radius 20–32 on everything                             | 4 for controls, 8 for cards, 12 top-only for sheets      |
| Soft blurred shadows on cards                          | 1 px rules; hard 2 px shadow only on primary buttons     |
| Centered marketing hero, 3 feature cards               | Left-aligned editorial header + data rows                |
| Fake testimonials, fake statistics, stock eco photos   | Real seeded data; typographic composition; empty states  |
| Confetti / bouncy springs / infinite background motion | 120–240 ms purposeful transitions; reduced-motion aware  |
| Placeholder-only form labels                           | Visible labels above fields                              |
| `Rs` with decimals everywhere                          | Whole rupees without `.00`; decimals only when paise ≠ 0 |

### 8.2 Design tokens

**Light**

| Token         | Hex       | Use                                              |
| ------------- | --------- | ------------------------------------------------ |
| `paper`       | `#F7F2E8` | App background                                   |
| `paperRaised` | `#FFFDF7` | Cards, sheets, inputs                            |
| `ink`         | `#16201A` | Primary text, borders, icons                     |
| `inkSoft`     | `#4E5A50` | Secondary text                                   |
| `inkMuted`    | `#626B61` | Captions, metadata (≥ 4.5:1 on paper)            |
| `rule`        | `#D8CEBB` | Hairline dividers, input borders                 |
| `ruleStrong`  | `#B9AC94` | Emphasised divider                               |
| `moss`        | `#1F4D36` | Primary action, success                          |
| `mossDeep`    | `#143324` | Pressed/active                                   |
| `mossSoft`    | `#DDE7DC` | Success tint                                     |
| `ochre`       | `#B4740A` | Accent underline, stamp borders (not small text) |
| `ochreInk`    | `#8A5A00` | Accent text (≥ 5.3:1)                            |
| `ochreSoft`   | `#F2E3C4` | Warning tint                                     |
| `kraft`       | `#E6D7BB` | Decorative blocks, tab bar base                  |
| `rust`        | `#A33A24` | Destructive, error                               |
| `rustSoft`    | `#F3DDD6` | Error tint                                       |
| `teal`        | `#2C5F63` | Weighed/info                                     |
| `tealSoft`    | `#DCE8E8` | Info tint                                        |

**Dark**

| Token          | Hex       |
| -------------- | --------- |
| `night`        | `#10140E` |
| `nightRaised`  | `#191F17` |
| `nightSurface` | `#1F261D` |
| `paperText`    | `#EFE9DA` |
| `textSoft`     | `#C3CABD` |
| `textMuted`    | `#9DA695` |
| `nightRule`    | `#343C32` |
| `mossLight`    | `#8FC29B` |
| `ochreLight`   | `#E8B65E` |
| `rustLight`    | `#E68E77` |
| `tealLight`    | `#8CC3C7` |

In dark mode the primary button is `mossLight` with `night` text; primary text is `paperText` on `night`. Both themes are first-class and tested.

**Type scale**

| Role         | Family / weight | Size / height | Extra                   |
| ------------ | --------------- | ------------- | ----------------------- |
| `display`    | Fraunces 600    | 34 / 40       | letterSpacing −0.5      |
| `h1`         | Fraunces 600    | 28 / 34       | —                       |
| `h2`         | Fraunces 600    | 22 / 28       | —                       |
| `title`      | Inter Tight 600 | 18 / 24       | —                       |
| `body`       | Inter Tight 400 | 15 / 22       | —                       |
| `bodyStrong` | Inter Tight 500 | 15 / 22       | —                       |
| `label`      | Plex Mono 500   | 12 / 16       | uppercase, tracking 1.2 |
| `caption`    | Inter Tight 400 | 12 / 16       | —                       |
| `moneyXl`    | Fraunces 600    | 40 / 44       | tabular figures         |
| `money`      | Plex Mono 500   | 15 / 20       | tabular figures         |

**Space / radius / elevation / motion**

| Token     | Values                                                              |
| --------- | ------------------------------------------------------------------- |
| Spacing   | 4, 8, 12, 16, 24, 32, 48                                            |
| Radius    | `xs` 2, `sm` 4 (controls), `md` 8 (cards), `lg` 12 (sheet top only) |
| Elevation | Cards: none. Primary button: hard `Offset(2,2)` ink shadow, blur 0  |
| Durations | fast 120 ms, base 180 ms, slow 240 ms                               |
| Curves    | `easeOutCubic` enter, `easeInCubic` exit                            |

Text scaling must be respected; layouts use `Wrap`/`Flexible`, never fixed-height text boxes. No text below 12 sp.

### 8.3 Fonts and assets

Bundle static weights (OFL) in `assets/fonts/`:

- `Fraunces-SemiBold.ttf`, `Fraunces-Bold.ttf`
- `InterTight-Regular.ttf`, `InterTight-Medium.ttf`, `InterTight-SemiBold.ttf`
- `IBMPlexMono-Regular.ttf`, `IBMPlexMono-Medium.ttf`

Declare in `pubspec.yaml`. Do not use runtime font fetching; the demo must work without internet fonts. No images are required for v1. Icons come from `phosphor_flutter`.

### 8.4 Component inventory (Sajid-owned)

All are in `lib/core/widgets/` and exported by `widgets.dart`. Feature code must use these rather than raw `Container`/`ElevatedButton` styling.

| Widget              | Constructor (required params first)                                                                                                                                                                              | Notes                                                  |
| ------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------ |
| `PaperScaffold`     | `{required Widget child, PreferredSizeWidget? appBar, Widget? bottomBar, EdgeInsets padding = const EdgeInsets.all(16)}`                                                                                         | Paper background + grain + safe area                   |
| `SectionHeader`     | `{required String kicker, required String title, String? actionLabel, VoidCallback? onAction}`                                                                                                                   | Mono uppercase kicker + Fraunces title                 |
| `LedgerTabBar`      | `{required List<LedgerTabItem> items, required int index, required ValueChanged<int> onTap}`                                                                                                                     | Custom 4-tab bar; icon + label; ochre active underline |
| `PrimaryButton`     | `{required String label, required VoidCallback? onPressed, bool loading = false, IconData? icon, bool expand = true}`                                                                                            | Moss, hard shadow, disabled while loading              |
| `SecondaryButton`   | `{required String label, VoidCallback? onPressed, IconData? icon, bool danger = false}`                                                                                                                          | 1.5 px ink/rust border                                 |
| `AppTextField`      | `{required String label, TextEditingController? controller, String? helper, String? error, TextInputType? keyboardType, int? maxLength, int maxLines = 1, ValueChanged<String>? onChanged, bool enabled = true}` | Visible label, focus ring, error below                 |
| `KgField`           | `{required String label, required int grams, required ValueChanged<int> onChanged, int minGrams = 100, int maxGrams = 500000}`                                                                                   | kg display, 0–3 decimals, mono suffix                  |
| `MoneyText`         | `{required int paisa, MoneyStyle style = MoneyStyle.body, Color? color}`                                                                                                                                         | `MoneyStyle.hero/body/mono`; tabular                   |
| `StampChip`         | `{required BookingStatus status, bool compact = false}`                                                                                                                                                          | Rotated outline stamp + icon + label                   |
| `WeighSlipCard`     | `{required String slipNo, required Widget child, Widget? footer}`                                                                                                                                                | Perforated receipt container                           |
| `ReceiptCard`       | `{required Receipt receipt, required Booking booking}`                                                                                                                                                           | Full receipt layout                                    |
| `PerforatedDivider` | `{double dash = 4, double gap = 4}`                                                                                                                                                                              | Dotted rule painter                                    |
| `LedgerRow`         | `{required String label, required String value, Widget? leading, bool strong = false}`                                                                                                                           | Label/value with hairline                              |
| `BookingTimeline`   | `{required Booking booking}`                                                                                                                                                                                     | Six states, current highlighted                        |
| `EmptyState`        | `{required IconData icon, required String title, required String message, String? actionLabel, VoidCallback? onAction}`                                                                                          | Specific copy, not "No data"                           |
| `ErrorState`        | `{required AppFailure failure, required VoidCallback onRetry}`                                                                                                                                                   | Cause + retry                                          |
| `LoadingBlock`      | `{int lines = 3}`                                                                                                                                                                                                | Static skeleton, no infinite shimmer on dashboards     |
| `AreaDropdown`      | `{required String? value, required ValueChanged<String?> onChanged, String label = 'Area'}`                                                                                                                      | Uses `Areas.all`                                       |
| `SlotPicker`        | `{required DateTime? date, required PickupSlot? slot, required void Function(DateTime, PickupSlot) onChanged}`                                                                                                   | Today..+14, 3 slots                                    |
| `PriceTag`          | `{required int pricePerKgPaisa}`                                                                                                                                                                                 | `Rs 30/kg` with mono                                   |
| `InfoNote`          | `{required String text, IconData icon = PhosphorIconsRegular.info}`                                                                                                                                              | Disclaimer/helper band                                 |
| `showAppSnack`      | `(BuildContext context, String message, {bool isError = false})`                                                                                                                                                 | Themed snackbar                                        |
| `showConfirmDialog` | `(BuildContext context, {required String title, required String message, required String confirmLabel, bool danger = false}) → Future<bool>`                                                                     | Destructive confirmation                               |

Usage rules: one primary CTA per screen; secondary actions below or as text; all icons 24 dp (20 dp inside dense rows); all tappables ≥ 48 dp; `Semantics` labels for icon-only buttons.

### 8.5 Information architecture

```mermaid
flowchart TD
  L[Login] --> S[Sign up]
  S --> P{Pending collector?}
  P -->|yes| PA[Pending approval]
  P -->|no| R{Role}
  R -->|customer| CH[Customer shell]
  R -->|collector| KH[Collector shell]

  CH --> CHome[Home]
  CH --> CCat[Catalogue]
  CH --> CPick[Pickups]
  CH --> CProf[Profile]
  CHome --> Est[Estimate]
  Est --> Req[Request pickup]
  Req --> CDetail[Booking detail]
  CPick --> CDetail
  CDetail --> Rec[Receipt]

  KH --> KJobs[Jobs]
  KH --> KAct[Active]
  KH --> KEarn[Earnings]
  KH --> KProf[Profile]
  KJobs --> KJob[Job detail]
  KJob --> KWeigh[Weigh]
  KAct --> KWeigh
```

Customer tabs: **Home · Catalogue · Pickups · Profile**.
Collector tabs: **Jobs · Active · Earnings · Profile**.
Bottom bar only on tab roots and their in-shell children; focused flows (estimate, request, receipt, detail, weigh) are full-screen with a back affordance.

### 8.6 Routes

| Path                                   | Name                 | Screen class                | Owner   | Arg / extra                        |
| -------------------------------------- | -------------------- | --------------------------- | ------- | ---------------------------------- |
| `/login`                               | `login`              | `LoginScreen`               | Sajid   | —                                  |
| `/signup`                              | `signup`             | `SignUpScreen`              | Sajid   | —                                  |
| `/pending`                             | `pending`            | `PendingApprovalScreen`     | Sajid   | —                                  |
| `/suspended`                           | `suspended`          | `SuspendedScreen`           | Sajid   | —                                  |
| `/customer/home`                       | `customerHome`       | `CustomerHomeScreen`        | Sajid   | —                                  |
| `/customer/catalog`                    | `catalog`            | `CatalogScreen`             | Nouman  | —                                  |
| `/customer/catalog/:materialId`        | `materialDetail`     | `MaterialDetailScreen`      | Nouman  | `materialId`                       |
| `/customer/estimate`                   | `estimate`           | `EstimateScreen`            | Nouman  | optional `List<BookingItemInput>?` |
| `/customer/request`                    | `request`            | `RequestPickupScreen`       | Nouman  | optional `List<BookingItemInput>?` |
| `/customer/pickups`                    | `pickups`            | `PickupsScreen`             | Nouman  | —                                  |
| `/customer/pickups/:bookingId`         | `pickupDetail`       | `BookingDetailScreen`       | Sajid   | `bookingId`                        |
| `/customer/pickups/:bookingId/receipt` | `receipt`            | `ReceiptScreen`             | Nouman  | `bookingId`                        |
| `/customer/profile`                    | `customerProfile`    | `ProfileScreen`             | Nouman  | —                                  |
| `/collector/jobs`                      | `collectorJobs`      | `CollectorJobsScreen`       | Hasnain | —                                  |
| `/collector/jobs/:bookingId`           | `collectorJobDetail` | `CollectorJobDetailScreen`  | Hasnain | `bookingId`                        |
| `/collector/active`                    | `collectorActive`    | `CollectorActiveJobsScreen` | Hasnain | —                                  |
| `/collector/active/:bookingId`         | `collectorWeigh`     | `CollectorWeighScreen`      | Hasnain | `bookingId`                        |
| `/collector/earnings`                  | `collectorEarnings`  | `CollectorEarningsScreen`   | Hasnain | —                                  |
| `/collector/profile`                   | `collectorProfile`   | `ProfileScreen`             | Nouman  | —                                  |
| `/dev/gallery`                         | `devGallery`         | `DevGalleryScreen`          | Sajid   | debug only                         |

`AppRoutes` exposes static strings and builders, e.g. `AppRoutes.pickupDetail(String id)`. No string literals in features.

`redirect` rules:

| Session | Profile      | Account     | Destination                                        |
| ------- | ------------ | ----------- | -------------------------------------------------- |
| none    | —            | —           | `/login` (unless already on `/login` or `/signup`) |
| present | null/loading | —           | stay on splash (gate)                              |
| present | collector    | `pending`   | `/pending`                                         |
| present | any          | `suspended` | `/suspended`                                       |
| present | customer     | `active`    | customer paths only                                |
| present | collector    | `active`    | collector paths only                               |

Wrong-role access redirects to that role's home.

### 8.7 Screen specifications

Each screen: **purpose · data · layout · states · acceptance**. All screens use `PaperScaffold`, tokens and the component library.

**S01 LoginScreen** — Sajid
Email + password fields, primary "Sign in", text link "Create an account".
States: idle, submitting (button spinner + disabled), auth error (inline banner), network error (retry).
Acceptance: wrong password shows the specific message; success follows the role redirect.

**S02 SignUpScreen** — Sajid
Fields: full name, phone, email, password, role segmented control (Customer / Kabariwala), helper text explaining approval for collectors. Submit creates account and profile via the auth trigger.
States: validation inline, submitting, `PHONE_INVALID` / `user_already_exists` mapped.
Acceptance: collector lands on `/pending`; customer lands on `/customer/home`.

**S03 PendingApprovalScreen** — Sajid
Editorial copy: "Your collector account is being verified." Shows the account email; "Sign out" secondary.
Acceptance: no tab bar, no way to accept jobs.

**S04 SuspendedScreen** — Sajid
Explains the account is suspended; support note; sign out.

**S05 CustomerHomeScreen** — Sajid
Greeting ("Assalam-o-Alaikum," + first name), `SectionHeader` "Today's rates" with a horizontal strip of 3–4 `PriceTag`s, active pickup `WeighSlipCard` (if any), two actions: **Estimate value**, **Book a pickup**, and a text link to Catalogue.
States: loading skeleton, no active pickup (quiet empty row), error banner on prices only.
Acceptance: tapping the active slip opens detail; prices match catalogue.

**S06 CatalogScreen** — Nouman
Search field, category chips (All, Paper, Plastic, Metal, Glass, E-waste), `ListView.builder` of ledger rows: name + category, `PriceTag`, "updated 2 h ago", chevron.
States: loading (6 skeleton rows), empty search ("No materials match \"x\"."), error with retry, pull-to-refresh.
Acceptance: 8 seeded materials; search is case-insensitive; price age updates on refresh.

**S07 MaterialDetailScreen** — Nouman
Material name (Fraunces), category stamp, large `PriceTag`, "Reference price · updated …", short description, `InfoNote` explaining the final price is based on weight at pickup, secondary "Add to estimate" returning the selected material.
Acceptance: no write occurs; back returns to catalogue with state preserved.

**S08 EstimateScreen** — Nouman
Material picker (bottom sheet or inline list), each selected row with `KgField`, running `MoneyText` hero, `InfoNote`: "Estimate only. Final amount is calculated by the server after weighing." Primary "Continue to request".
States: empty selection (disabled CTA + guidance), invalid kg inline, > 8 materials blocked.
Acceptance: 10 kg paper at Rs 30 → Rs 300; total is the sum of `Pricing.lineTotalPaisa`; no network write.

**S09 RequestPickupScreen** — Nouman
Sections: **Pickup** (address, area dropdown, city read-only "Islamabad", `SlotPicker`), **Materials** (editable list prefilled from estimate; add/remove), **Notes** (optional, 300), summary with estimate + disclaimer. Primary "Send request".
States: per-field validation, submitting with disabled button, `PRICE_MISSING` banner, success → `pickupDetail`.
Acceptance: double tap creates one booking; server estimate equals the UI estimate for the same prices; snapshot visible in detail.

**S10 PickupsScreen** — Nouman
Segmented control **Active / Completed**; cards (`WeighSlipCard` compact): slip no, date/slot, stamp, item count, total. Active includes requested/accepted/in_progress/weighed; completed includes completed/cancelled with the right stamp.
States: loading, empty active ("No pickups yet. Estimate your scrap to get started." with CTA), empty completed, error.
Acceptance: status changes appear without restart (stream or refresh on resume).

**S11 BookingDetailScreen** — Sajid
Slip header, `BookingTimeline`, item ledger (estimated vs actual grams, snapshot price, line total), totals, counterpart card (collector name/phone when assigned), actions: cancel (requested/accepted), confirm (weighed), view receipt (completed). Realtime subscription.
States: loading, not found, error, action in progress, confirmed state.
Acceptance: confirm creates one transaction; second confirm shows `INVALID_STATE`; cancel unavailable after in_progress.

**S12 ReceiptScreen** — Nouman
`ReceiptCard`: brand, receipt no, slip no, date, parties (first names), item table, total, "Cash received", "Price locked at booking" note. Secondary "Done".
Acceptance: values match booking/transaction; no editing; readable in dark mode.

**S13 ProfileScreen** — Nouman (shared by both roles)
Avatar = initials stamp, name, role badge (`CUSTOMER` / `KABARIWALA`), account status, editable fields (name, phone, area, city), primary "Save changes", secondary "Sign out" separated at the bottom with a rule.
States: loading, saving, validation, success snack, auth error.
Acceptance: role/status not editable; sign out clears session and returns to login.

**S14 CollectorJobsScreen** — Hasnain
Header "Open pickups" + area filter chip row (All + `Areas.all`), list of `JobCard`: area + city, date/slot, "3 materials · 17 kg", estimate, "View".
States: loading, empty ("No open pickups right now. Pull to refresh."), error, pull-to-refresh.
Acceptance: no customer name/phone/address anywhere; only requested jobs.

**S15 CollectorJobDetailScreen** — Hasnain
Job header, area, slot, item count, total kg, estimate, privacy note ("Exact address is shared after you accept."), primary "Accept pickup" with confirm dialog.
States: accepting, `BOOKING_ALREADY_TAKEN` ("Another kabariwala took this one." + back/refresh), `COLLECTOR_NOT_ACTIVE`, gone (job no longer available).
Acceptance: success navigates to weigh/active; race loser sees the specific message.

**S16 CollectorActiveJobsScreen** — Hasnain
List of accepted/in_progress/weighed jobs with stamp and next action ("Start trip", "Enter weights", "Waiting for customer").
States: empty ("Accepted pickups will appear here."), error, refresh.
Acceptance: only own jobs; statuses accurate.

**S17 CollectorWeighScreen** — Hasnain
Slip header, customer first name + phone **after accept**, address, item rows with `KgField` prefilled from estimate, submit "Record weights". After submit: read-only line totals and final total from the RPC, `InfoNote` "Final total is calculated by SmartKabari from the booking price."
States: accepted (start trip first), in_progress (form), weighed (read-only), submitting, `INVALID_QUANTITY`, `INVALID_STATE`.
Acceptance: client never computes/displays a total before the RPC; after submit it displays the returned integer.

**S18 CollectorEarningsScreen** — Hasnain
Hero total (Fraunces `moneyXl`), jobs count, list of `LedgerRow`s (slip, date, amount). Empty state explains earnings appear after completed pickups.
Acceptance: total equals the sum of `entries.amountPaisa`.

**S19 DevGalleryScreen** — Sajid (debug only)
Shows colours, type scale, buttons, inputs, stamps, slip, receipt, empty/error states. Used to keep B/C aligned. Not reachable in release.

### 8.8 Copy voice

- Plain, calm, specific. No exclamation marks. No emoji.
- Use local nouns: _kabariwala_, _pickup_, _reference price_, _slip_.
- Money: `Rs 1,240`, `Rs 37.50`.
- Status labels: _Looking for a kabariwala_, _Kabariwala assigned_, _Trip started_, _Weights recorded_, _Completed_, _Cancelled_.
- Error: cause + next step. "We couldn't load today's rates. Check your connection and try again."
- Empty: explain what will appear and the next action. "No pickups yet. Estimate your scrap to see what it's worth."
- Never blame the user. Never say "Oops".

### 8.9 Accessibility checklist (per screen)

- [ ] Every interactive element ≥ 48×48 dp and has a visible pressed state.
- [ ] Icon-only controls have `Semantics(label: …)`.
- [ ] Text contrast ≥ 4.5:1 in light and dark.
- [ ] Status is conveyed by icon + text, not colour alone.
- [ ] Form fields have visible labels, helper text where needed, errors below the field, and are announced.
- [ ] Focus order follows visual order; after a validation error, focus moves to the first invalid field.
- [ ] Works at 200% text scale; primary CTA remains reachable.
- [ ] Motion respects `MediaQuery.disableAnimations`.
- [ ] No information is hidden behind hover or long-press only.

### 8.10 Motion and feedback

| Interaction         | Motion                                                 |
| ------------------- | ------------------------------------------------------ |
| Button press        | Translate 2 px, shadow collapses, 80 ms                |
| Screen push         | Fade-through 180 ms (`easeOutCubic`); no default slide |
| Bottom sheet        | Slide up 240 ms; scrim 45% ink                         |
| Status stamp change | Scale 0.92 → 1 + fade, 160 ms, once                    |
| Snackbar            | Slide up 180 ms, auto-dismiss 4 s                      |
| Loading > 300 ms    | Static skeleton blocks                                 |

No looping shimmer on the home screen, no parallax, no confetti. Reduced motion disables transform animations and keeps opacity fades ≤ 80 ms.

### 8.11 Dark mode

Implemented from the same token names via `ThemeExtension`; no feature-level colour checks. `ThemeMode.system` by default. The grain opacity drops to 2.5% in dark. Stamps use the light variants (`mossLight`, `ochreLight`, `rustLight`, `tealLight`) with `night` text. Both themes are exercised on every screen before a PR is opened.

## 9. Collaboration model

### 9.1 Ownership matrix (exclusive write access)

| Path / glob                                                                                                 | Owner    | Others    |
| ----------------------------------------------------------------------------------------------------------- | -------- | --------- | ------- | ------------- | ------ | --------- |
| `pubspec.yaml`, `pubspec.lock`, `analysis_options.yaml`, `.gitignore`, `README.md`, `docs/**`, `prompts/**` | Sajid    | read only |
| `android/**`, `assets/**`, `config/**`                                                                      | Sajid    | read only |
| `lib/main.dart`, `lib/app.dart`                                                                             | Sajid    | read only |
| `lib/core/**`                                                                                               | Sajid    | read only |
| `lib/domain/**`                                                                                             | Sajid    | read only |
| `lib/data/**`                                                                                               | Sajid    | read only |
| `lib/features/auth/**`, `shell/**`, `home/**`, `booking/**`                                                 | Sajid    | read only |
| `lib/features/gallery/**`                                                                                   | Sajid    | read only |
| `supabase/**`                                                                                               | Sajid    | read only |
| `.github/**`                                                                                                | Sajid    | read only |
| `lib/features/catalog/**`                                                                                   | Nouman   | read only |
| `lib/features/estimate/**`                                                                                  | Nouman   | read only |
| `lib/features/request/**`                                                                                   | Nouman   | read only |
| `lib/features/pickups/**`                                                                                   | Nouman   | read only |
| `lib/features/profile/**`                                                                                   | Nouman   | read only |
| `test/features/catalog                                                                                      | estimate | request   | pickups | profile/\*\*` | Nouman | read only |
| `lib/features/collector/**`                                                                                 | Hasnain  | read only |
| `test/features/collector/**`                                                                                | Hasnain  | read only |

> The shared files are a **contract**. B and C consume them; they do not extend them. If something is missing, they stop and request a small "contract PR" from Sajid before continuing.

### 9.2 Conflict prevention rules

1. **One folder, one owner.** No two people edit the same file in the same week.
2. **Contracts first.** Route names, screen class names, repository interfaces, model fields and widget signatures are fixed in this document and created in M0. B/C fill in screen bodies; they do not rename classes or change constructor signatures.
3. **No shared-code edits in feature PRs.** A feature PR that touches `lib/core`, `lib/domain`, `lib/data`, `pubspec.yaml` or `supabase/` is closed with a request to split it.
4. **No new dependencies.** A needed package is proposed in an issue; Sajid adds it in a contract PR.
5. **Rebase before PR.** `git fetch upstream && git rebase upstream/main`; resolve only in owned files.
6. **Small PRs.** ≤ 400 changed lines excluding tests and formatting; one concern per PR.
7. **Import barrels.** Feature code imports `package:smartkabari/core/widgets/widgets.dart` and specific domain files, never deep paths into another feature.
8. **Formatting.** `dart format .` before commit; CI rejects unformatted code.

### 9.3 Git workflow

Sajid creates `SmartKabari` ***https://github.com/sajidullahkhan08/SmartKabari.git*** on GitHub with `main` as the protected branch (require PR review, require CI). Each student:

```bash
# 1. Fork on GitHub, then:
git clone https://github.com/<your-user>/smartkabari-flutter.git
cd SmartKabari
git remote add upstream https://github.com/sajidullahkhan08/SmartKabari.git
git fetch upstream

# 2. Branch from the latest foundation
git checkout -b part-b/catalog-estimate upstream/main

# 3. Work in owned files only
dart format .
flutter analyze
flutter test

# 4. Commit (conventional commits)
git add lib/features/catalog test/features/catalog
git commit -m "feat(part-b): add catalogue list with price age"

# 5. Rebase and push
git fetch upstream && git rebase upstream/main
git push -u origin part-b/catalog-estimate
```

Open a PR **to `main`** with the template in §9.4. Sajid reviews, requests changes or squash-merges. Do not merge your own PR.

**Branch names**

| Owner   | Branches                                                                                |
| ------- | --------------------------------------------------------------------------------------- |
| Sajid   | `part-a/foundation`, `part-a/auth-shell`, `part-a/booking-detail`, `part-a/integration` |
| Nouman  | `part-b/catalog-estimate`, `part-b/request-pickups`, `part-b/receipt-profile`           |
| Hasnain | `part-c/jobs-accept`, `part-c/weigh-earnings`                                           |

**Commit types:** `feat`, `fix`, `test`, `docs`, `refactor`, `chore`, `style`. Scope is the part or module: `feat(part-c): add weigh form`.

### 9.4 PR template

```markdown
## Part / module

Part B — Catalogue + estimate

## What changed

- ...

## Contracts used (no changes)

- CatalogRepository.fetchMaterials
- AppRoutes.materialDetail
- PriceTag, LedgerRow, EmptyState

## Verification

- [ ] `flutter analyze` clean
- [ ] `flutter test` green (list new tests)
- [ ] Manual run on emulator (API level: \_\_), light + dark
- [ ] Light/dark screenshots attached
- [ ] 200% text scale checked
- [ ] No files outside my ownership touched (`git diff --name-only upstream/main...HEAD`)

## Screens / states covered

loading · empty · error · success

## Known gaps / follow-ups

- ...

## Blocked on

- none / contract PR needed for ...
```

### 9.5 Definition of Done

A task is done only when **all** are true:

- Behaviour matches the acceptance criteria in §3.6/§8.7.
- `flutter analyze` reports zero issues; `flutter test` passes.
- Loading, empty, error and success states exist.
- Light and dark themes verified.
- 48 dp targets and TalkBack labels present.
- No hardcoded hex, no raw `ElevatedButton`, no `Navigator.push`.
- No writes outside the repository (no `.insert/.update/.delete`).
- No client money maths for stored values.
- PR template complete with screenshots.
- Docs updated only if Sajid asked (feature docs live in this file).

### 9.6 Review checklist (Sajid)

- [ ] Ownership respected (`git diff --name-only`).
- [ ] Contracts unchanged; no renamed classes/fields.
- [ ] Reads through repository; no Supabase import in features.
- [ ] No client totals; displays server values.
- [ ] Error codes mapped, not raw exceptions.
- [ ] States complete; empty copy specific.
- [ ] Design tokens only; one primary CTA; no banned patterns.
- [ ] Accessibility checks done.
- [ ] Tests meaningful (not snapshot-only).
- [ ] CI green; branch rebased.

### 9.7 Rules for the AI agents (Antigravity, Claude, etc.)

1. **Read first.** Read `docs/00_MASTER_SPEC.md` fully and your part guide fully before editing. Do not skim.
2. **Obey ownership.** Only edit paths listed for your part. Run `git diff --name-only` before committing.
3. **No invented backend.** Use the RPCs and repositories in §7. Do not add tables, columns, functions or endpoints. If a contract is missing, stop and write a short "Blocked" note in the PR.
4. **No fake runtime data.** Fakes only in `test/`. The running app must hit Supabase.
5. **No fake success.** If a call fails, show the error; never show a success screen with no server confirmation.
6. **No secrets, no credentials, no service keys.** Never print tokens in logs.
7. **Use the design system.** If a component is missing, use the closest existing one and note it; do not invent a new visual language.
8. **Verify before claiming.** Run `flutter analyze`, `flutter test`, and the app. Report exact commands and results.
9. **Keep the diff small.** Do not reformat unrelated files, do not upgrade packages, do not "clean up" shared code.
10. **Ask through the PR.** A question is a PR comment, not a silent assumption.

---

## 10. Roadmap and milestones

### 10.1 Milestones

| ID  | Milestone          | Owner            | Exit criteria                                                                                                                                                          | Tag                 |
| --- | ------------------ | ---------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------- |
| M0  | Foundation         | Sajid            | Repo builds; design system + gallery; domain contracts; Supabase migrations + seed + audit; auth + role gate; shells; placeholder screens for all B/C routes; CI green | `v0.1.0-foundation` |
| M1  | Customer discovery | Nouman           | Catalogue, material detail, estimate merged; prices from DB; tests                                                                                                     | —                   |
| M2  | Request + jobs     | Nouman + Hasnain | Request creates a booking; pickups list; open jobs; atomic accept                                                                                                      | `v0.3.0-flow`       |
| M3  | Execution          | Hasnain + Sajid  | Start, weigh, server total; customer detail, confirm, receipt link                                                                                                     | —                   |
| M4  | Integration        | Sajid            | Realtime, error mapping, RLS audit, race test, both themes, a11y pass                                                                                                  | `v0.8.0-rc`         |
| M5  | Demo polish        | All              | Bug bash, seeded demo data, screenshots, README, viva rehearsal                                                                                                        | —                   |
| M6  | Release            | Sajid            | APK, final report, tag                                                                                                                                                 | `v1.0.0`            |

### 10.2 Weekly plan

| Week | Sajid                                                | Nouman                                                                                               | Hasnain                                                                              |
| ---- | ---------------------------------------------------- | ---------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------ |
| 1    | M0: scaffold, theme, contracts, migrations, auth, CI | Read docs; set up fork/emulator; build static catalogue against interface; unit tests for formatters | Read docs; set up fork/emulator; build static jobs list with `JobCard`; widget tests |
| 2    | Home, shells, booking detail skeleton; review PRs    | Catalogue + detail PR; start estimate                                                                | Jobs list + detail PR; start accept flow                                             |
| 3    | Booking detail + confirm + realtime; contract fixes  | Request form + pickups list PR                                                                       | Accept + active jobs PR                                                              |
| 4    | Integration: errors, race test, RLS audit, a11y      | Receipt + profile PR; bug fixes                                                                      | Weigh + earnings PR; bug fixes                                                       |
| 5    | Demo data, screenshots, README, viva script          | Viva rehearsal; fix own bugs                                                                         | Viva rehearsal; fix own bugs                                                         |
| 6    | Release APK, report, buffer                          | Support                                                                                              | Support                                                                              |

### 10.3 Dependency graph

```mermaid
flowchart LR
  M0 --> B1[Catalogue + estimate]
  M0 --> C1[Jobs list]
  B1 --> B2[Request + pickups]
  C1 --> C2[Accept + active]
  B2 --> C3[Weigh]
  C2 --> C3
  C3 --> M4[Integration]
  B2 --> M4
  M4 --> M5[Demo]
  M5 --> M6[Release]
```

Merge order: **M0 → B1 → C1 → B2 → C2 → C3 → Sajid detail/confirm/integration → M5**. If C finishes early, they may merge after B2 so real bookings exist for testing.

### 10.4 Cut list (if time runs out)

Cut in this order, never fake:

1. Earnings screen (keep collector history as simple list).
2. Material detail screen (catalogue row expands).
3. Relative price age ("updated recently").
4. Dark mode (ship light only; document).
5. Profile editing (read-only profile).

Never cut: auth, create booking, atomic accept, server totals, confirm/receipt, RLS.

### 10.5 Demo script (10 minutes)

1. **0:00** Show the problem slide: no rate, no receipt.
2. **0:30** Sign in as Ayesha; show reference prices; open estimate; 10/5/2 kg; total Rs 1,240; disclaimer.
3. **1:30** Request pickup; area G-11; tomorrow morning; send.
4. **2:30** Sign in as Rashid on the second emulator; Jobs shows "G-11 · 17 kg · Rs 1,240" with no identity.
5. **3:15** Race demo: both emulators tap accept; one wins, one gets "Another kabariwala took this one."
6. **4:15** Ayesha's screen flips to "Kabariwala assigned" without refresh.
7. **5:00** Rashid starts the trip; enters 9.6 / 4.9 / 1.8 kg; server shows Rs 1,158.00.
8. **6:15** Ayesha sees the breakdown and snapshot note; confirms cash.
9. **7:00** Receipt appears; Rashid's earnings update.
10. **7:45** Show Supabase table editor: booking status, items with snapshot prices, one transaction.
11. **8:30** Show RLS: run the security audit and a `curl` cross-user read returning `[]`.
12. **9:15** Close: what is out of scope and why; what we learned.

Rehearse twice. Have screenshots of every step in case the network fails.

### 10.6 Risk register

| Risk                              | Likelihood | Impact           | Mitigation                                                  |
| --------------------------------- | ---------- | ---------------- | ----------------------------------------------------------- |
| Supabase free project pauses      | Medium     | Demo fails       | Wake 1 h before; keep screenshots                           |
| Network failure in viva           | Medium     | Demo stalls      | Offline screenshots + local DB dump; two networks (hotspot) |
| RLS misconfiguration exposes data | Medium     | Security failure | Audit script + cross-user curl in CI/manual                 |
| Merge conflicts                   | Medium     | Lost time        | Ownership globs, small PRs, rebase daily                    |
| Scope creep                       | High       | Nothing finished | §1.6 out-of-scope list; cut list                            |
| Time zone/date bugs               | Low        | Wrong slot       | Calendar date + slot, no UTC conversion                     |
| Font licensing                    | Low        | Build issue      | OFL fonts bundled with license file                         |
| Two agents edit a shared file     | Medium     | Broken build     | Ownership enforced in review                                |
| Collector never approved          | Low        | Cannot demo      | Approval SQL in §12.4, checked in M5                        |
| Money rounding mismatch           | Low        | Wrong totals     | Shared test vectors in SQL and Dart                         |

---

## 11. Testing strategy

### 11.1 Pyramid

| Level       | Tool            | What                                                              |
| ----------- | --------------- | ----------------------------------------------------------------- |
| Unit (most) | `flutter test`  | Formatters, pricing, enums, validators, controllers with fakes    |
| Widget      | `flutter_test`  | Screen states, navigation calls, validation, accessibility labels |
| Database    | SQL + `curl`    | RLS, grants, state machine, race, rounding                        |
| Manual      | Emulator/device | Two-role loop, realtime, themes, text scale                       |

No golden tests in v1 (brittle across machines and fonts).

### 11.2 Required unit tests

| Test                     | Cases                                                                                                         |
| ------------------------ | ------------------------------------------------------------------------------------------------------------- |
| `Money.format`           | 0 → `Rs 0`; 3000 → `Rs 30`; 124000 → `Rs 1,240`; 115800 → `Rs 1,158`; 3750 → `Rs 37.50`; 100000000 → grouping |
| `Weight.formatGrams`     | 0 → `0 kg`; 500 → `0.5 kg`; 9600 → `9.6 kg`; 17000 → `17 kg`                                                  |
| `Weight.parseKg`         | `10` → 10000; `9.6` → 9600; `0.333` → 333; empty/invalid → null; negative → null                              |
| `Pricing.lineTotalPaisa` | 10000×3000 → 30000; 9600×3000 → 28800; 1800×32000 → 57600; 1×1 → 0? (min grams prevents)                      |
| `Pricing.totalPaisa`     | Demo 124000; actual 115800                                                                                    |
| Status mapping           | `in_progress` ↔ `inProgress`; labels; terminal flags                                                          |
| Validators               | phone `03001234567`, `+923001234567`; reject `3001234567`, `0300-1234567`                                     |

### 11.3 Required widget tests

| Screen     | Cases                                                                                    |
| ---------- | ---------------------------------------------------------------------------------------- |
| Catalogue  | 8 rows render price; empty search; error + retry calls repository again                  |
| Estimate   | add material updates total; remove updates; disclaimer present; CTA disabled when empty  |
| Request    | empty address shows error; double submit calls create once; `PRICE_MISSING` shows banner |
| Pickups    | active/completed tabs; empty copy; card taps navigate                                    |
| Receipt    | values render; no edit controls                                                          |
| Profile    | save calls repository once; sign out confirmation                                        |
| Jobs       | no PII keys rendered; empty state; area filter                                           |
| Job detail | accept success navigates; `BOOKING_ALREADY_TAKEN` message                                |
| Weigh      | validation for 0/negative; submit passes map; total shown only after RPC result          |
| Earnings   | total equals sum                                                                         |

Tests override repository providers with hand-written fakes in the test file or `test/fakes.dart` owned by Sajid. Fakes must **not** be imported by `lib/`.

### 11.4 Database verification

**A. Security audit** — run `supabase/tests/security_audit.sql` (§6.13). Expected output documented in the PR.

**B. Cross-user REST matrix**

```bash
BASE="https://tvyfizasdwfexcgkixpd.supabase.co"
KEY="<publishable-key>"

# Tokens
TOKEN_A=$(curl -s -X POST "$BASE/auth/v1/token?grant_type=password" \
  -H "apikey: $KEY" -H "Content-Type: application/json" \
  -d '{"email":"customer.a@example.com","password":"..."}' | jq -r .access_token)

TOKEN_B=$(curl -s -X POST "$BASE/auth/v1/token?grant_type=password" \
  -H "apikey: $KEY" -H "Content-Type: application/json" \
  -d '{"email":"customer.b@example.com","password":"..."}' | jq -r .access_token)

BOOKING_A="<uuid of A's booking>"

# 1. B reads A's booking by id -> []
curl -s "$BASE/rest/v1/bookings?select=id&id=eq.$BOOKING_A" \
  -H "apikey: $KEY" -H "Authorization: Bearer $TOKEN_B"

# 2. B lists bookings -> only B's rows
curl -s "$BASE/rest/v1/bookings?select=id,customer_id" \
  -H "apikey: $KEY" -H "Authorization: Bearer $TOKEN_B"

# 3. anon reads materials -> permission denied (no anon grant)
curl -s "$BASE/rest/v1/materials?select=id" -H "apikey: $KEY"

# 4. authenticated tries to update a booking -> permission denied
curl -s -X PATCH "$BASE/rest/v1/bookings?id=eq.$BOOKING_A" \
  -H "apikey: $KEY" -H "Authorization: Bearer $TOKEN_A" \
  -H "Content-Type: application/json" -d '{"final_total_paisa":1}'
```

Expected: `[]`; only B rows; `permission denied`; `permission denied`.

**C. Race test** — two collectors on two emulators (or two `psql` sessions calling the RPC with different JWTs) accept the same booking. Exactly one `collector_id` set. Capture both responses.

**D. State machine test** — attempt each illegal transition through RPC; all return `INVALID_STATE`.

**E. Rounding test** — 9,600 g × Rs 30 = Rs 288.00; 4,900 × 60 = Rs 294.00; 1,800 × 320 = Rs 576.00; total Rs 1,158.00.

### 11.5 Manual test matrix

| Scenario                                        | Expected                                              |
| ----------------------------------------------- | ----------------------------------------------------- |
| Sign up customer                                | Customer shell, empty pickups                         |
| Sign up collector                               | Pending screen; approve via SQL; shell after re-login |
| Wrong password                                  | Specific error, no crash                              |
| Catalogue offline                               | Last data + banner; retry works                       |
| Request with 0 materials                        | Blocked inline                                        |
| Request with missing price (deactivate a price) | `PRICE_MISSING`, nothing written                      |
| Double-tap request                              | One booking                                           |
| Two collectors accept                           | One winner, one specific message                      |
| Collector starts before accept                  | Not reachable / `INVALID_STATE`                       |
| Weigh missing a material                        | Blocked with focus on the row                         |
| Weigh 0 kg                                      | Allowed, line total 0                                 |
| Confirm twice                                   | Second shows "already moved on"                       |
| Cancel after in_progress                        | Not available                                         |
| Dark mode every screen                          | Readable, no invisible text                           |
| 200% text scale                                 | No clipped CTAs                                       |
| TalkBack on booking detail                      | Status and totals announced                           |
| Airplane mode during accept                     | Error + retry, no fake success                        |

---

## 12. Operations

### 12.1 One-time Supabase setup (Sajid)

1. Rotate the database password (§0.2).
2. Dashboard → **Authentication → Providers → Email**: enabled; keep **Confirm email ON** (see the 2026-12-21 decision log: the app is link-first with `smartkabari://auth-callback`; optional 6-digit code entry is behind the `AUTH_EMAIL_OTP` build flag).
3. **Authentication → Settings**: minimum password length 8. Add `smartkabari://auth-callback` to Redirect URLs and set the Site URL away from `localhost:3000`. **Free-plan note:** projects created on/after 2026-06-03 cannot edit auth email templates while using the built-in mailer, and the built-in mailer only delivers to project team addresses (max 2 emails/hour). Leave the default link-only templates as they are for the default link-first app flow; to email real users, configure **custom SMTP** (Authentication → SMTP, free, 30 emails/hour) or a Send Email hook, either of which also unlocks the templates. Only after adding `{{ .Token }}` to both templates should the app be built with `--dart-define=AUTH_EMAIL_OTP=true` to show the 6-digit code fields.
4. Install CLI: `npm i -g supabase` (or `npx supabase`).
5. In the repo: `supabase init` (once) and `supabase link --project-ref tvyfizasdwfexcgkixpd`.
6. `supabase db push` — applies `supabase/migrations/*` in order through `0013_platform_enablers.sql`. The CLI prompts for the DB password; never pass it on the command line or commit it.
7. Apply `supabase/seed.sql` in the SQL editor (or `psql`).
8. Verify Realtime: Database → Replication → `supabase_realtime` includes `bookings`, `profiles` and `notifications`.
9. Run `supabase/tests/security_audit.sql` (9 checks); save the output in the repo's PR/report.
10. Copy the **publishable** key into `config/dev.json` locally. Do not enable Phone auth: phone-number OTP is deferred.
11. Seed the hidden Admin Review allowlist manually in `public.admin_users` for the owner account (no client write path).

**Fallback without Docker:** use the SQL editor and paste each migration in filename order, then `seed.sql`. Do not edit a migration after applying it; add a new one.

### 12.2 Local env file

`config/dev.example.json` (committed):

```json
{
  "SUPABASE_URL": "https://YOUR-PROJECT-REF.supabase.co",
  "SUPABASE_PUBLISHABLE_KEY": "YOUR-PUBLISHABLE-KEY"
}
```

`config/dev.json` (git-ignored) holds the real values. Run:

```bash
flutter pub get
flutter run --dart-define-from-file=config/dev.json
```

### 12.3 Build and install

```bash
flutter clean
flutter pub get
flutter analyze
flutter test
flutter build apk --release --dart-define-from-file=config/dev.json
# android/app/build/outputs/flutter-apk/app-release.apk
adb install -r android/app/build/outputs/flutter-apk/app-release.apk
```

For the demo, a debug build is acceptable; release proves the build works. Keep the signing keystore out of the repo if you create one (debug signing is fine for the course).

### 12.4 Demo accounts and operator SQL

Create accounts through the app (real sign-ups). Then:

```sql
-- Approve a collector
update public.profiles
   set account_status = 'active', updated_at = now()
 where id = (select id from auth.users where email = 'collector.demo@example.com');

-- Change a reference price (append-only)
insert into public.material_prices (material_id, price_per_kg_paisa)
select id, 3200 from public.materials where slug = 'newspaper';

-- Inspect the demo booking
select b.slip_no, b.status, b.estimated_total_paisa, b.final_total_paisa,
       i.estimated_grams, i.actual_grams, i.price_per_kg_paisa, i.line_total_paisa
from public.bookings b
join public.booking_items i on i.booking_id = b.id
order by b.created_at desc;
```

Never run a "seed" that creates fake auth users or fake bookings for the demo. The demo uses real accounts and real requests.

### 12.5 Free-tier notes

- Projects on the free plan can pause after inactivity; open the dashboard before the viva.
- Free tier has storage/egress limits; this app stores only text and numbers, so usage is tiny.
- Do not rely on free backups as the only copy. Before the demo: `supabase db dump -f backup/schema.sql` and export the seed; keep the SQL migrations in Git (they are the real source of truth).

### 12.6 Troubleshooting

| Symptom                                      | Likely cause                             | Fix                                                            |
| -------------------------------------------- | ---------------------------------------- | -------------------------------------------------------------- |
| App shows configuration error                | `config/dev.json` missing/wrong key name | Use `--dart-define-from-file`, check `Env` keys                |
| Sign-up 500 "Database error saving new user" | Trigger raised (invalid phone/name)      | Fix input; check Auth logs; ensure trigger exists              |
| Collector lands in customer shell            | Profile role wrong                       | Check `profiles.role`; sign up again with collector role       |
| Lists empty but rows exist                   | RLS blocks the user                      | Check `customer_id`/`collector_id`; run as the right user      |
| `permission denied for table`                | Missing SELECT grant                     | Apply `0007_rls_and_grants.sql`                                |
| Realtime not updating                        | Table not in publication / RLS           | Add to publication; confirm the user can select the row        |
| `PGRST202` function not found                | Migrations not pushed / wrong params     | `supabase db push`; check parameter names                      |
| `BOOKING_ALREADY_TAKEN` in a solo test       | Booking already accepted                 | Create a new request                                           |
| Fonts render as boxes                        | Assets not declared / wrong family name  | Check `pubspec.yaml` and `AppTypography`                       |
| Dates off by one day                         | Converting `pickup_date` through UTC     | Parse as local calendar date; never `toUtc()` for date-only    |
| Build fails after package change             | Version conflict                         | `flutter pub get`; do not upgrade packages in a feature branch |
| Emulator cannot reach Supabase               | No internet / proxy                      | Test in Chrome or on a device; check DNS                       |

---

## 13. Appendices

### 13.1 Glossary

| Term            | Meaning                                                  |
| --------------- | -------------------------------------------------------- |
| Kabariwala      | Scrap collector                                          |
| Slip            | The booking document/reference (`SK-…`)                  |
| Reference price | Admin-published price per kg; not a guaranteed offer     |
| Snapshot        | The price copied into a booking item at creation         |
| Paisa           | 1/100 of a PKR; the storage unit for money               |
| RLS             | Row Level Security                                       |
| RPC             | Postgres function called through PostgREST               |
| Open job        | A `requested` booking without a collector                |
| Atomic accept   | A single conditional update that only one caller can win |

### 13.2 Requirement traceability

| Feature               | Screens         | Server object                               | Tests              |
| --------------------- | --------------- | ------------------------------------------- | ------------------ |
| F-01 Auth             | S01, S02        | `auth.users`, `profiles`, `handle_new_user` | widget + manual    |
| F-02 Approval         | S03, accept RPC | `profiles.account_status`                   | manual + race test |
| F-03 Profile          | S13             | `update_my_profile`                         | widget + unit      |
| F-04 Catalogue        | S06, S07        | `material_current_prices`                   | widget + unit      |
| F-05 Estimate         | S08             | `Pricing` (Dart only)                       | unit + widget      |
| F-06 Request          | S09             | `create_booking`                            | widget + SQL       |
| F-07 Open jobs        | S14             | `list_open_jobs`                            | widget + curl      |
| F-08 Accept           | S15             | `accept_booking`                            | race test          |
| F-09 Start            | S16, S17        | `start_booking`                             | SQL + widget       |
| F-10 Weigh            | S17             | `submit_weights`                            | unit + SQL         |
| F-11 Confirm/receipt  | S11, S12        | `confirm_booking`, `transactions`           | SQL + widget       |
| F-12 History/realtime | S10, S11        | `bookings`, Realtime                        | manual             |
| F-13 Earnings         | S18             | `transactions`                              | widget + SQL       |
| F-14 Security         | —               | RLS/grants                                  | audit + curl       |
| F-15 Design/a11y      | all             | —                                           | checklist          |

### 13.3 Viva questions to prepare

1. Why are totals computed in Postgres instead of Dart?
2. Show the exact SQL that prevents two collectors from accepting one booking.
3. What does `SECURITY DEFINER` do, and why does every function set `search_path = ''`?
4. How does RLS stop customer B from reading customer A's booking? Show the policy.
5. Why is there no admin profile role, and how do you manage prices and approvals without one?
6. Why store paisa and grams as integers? Show the rounding rule and a test.
7. What is a price snapshot and what problem does it solve?
8. What happens if the app loses network during confirm? Is there a partial write?
9. How do you prove the client cannot change the final total?
10. Why do open jobs hide the address and customer identity?
11. How does the app recover if the Realtime socket drops?
12. What is out of scope, and why is that a deliberate engineering choice?
13. How did three people work without merge conflicts?
14. What would you change for a production launch (email confirmation, backups, rate limits, admin tooling)?
15. Show one bug you found through testing and how you fixed it.

### 13.4 Decision log

| Date       | Decision                                               | Reason                                                 |
| ---------- | ------------------------------------------------------ | ------------------------------------------------------ |
| 2026-12-05 | New Flutter/Supabase repo, old Kotlin project archived | Course stack change; avoids Firebase/Gradle baggage    |
| 2026-12-05 | Core loop only for v1                                  | A complete, honest loop beats many half-features       |
| 2026-12-05 | Integer paisa + integer grams                          | Eliminates floating-point money errors; exact tests    |
| 2026-12-05 | No admin role; operator uses SQL                       | Eliminates privilege-escalation class of bugs          |
| 2026-12-05 | Writes only through RPC; no table write grants         | Server is the only source of truth                     |
| 2026-12-05 | No code generation (freezed/riverpod_gen)              | Three parallel agents would fight over generated files |
| 2026-12-05 | "Kraft Ledger" design system                           | Distinctive, feasible in Flutter, fits the product     |
| 2026-12-05 | Email confirmation off for the demo                    | No SMTP on free tier; documented trade-off             |
| 2026-12-05 | Riverpod without codegen + go_router                   | Testable, explicit, low merge surface                  |
| 2026-12-10 | Material icons replace `phosphor_flutter` 2.1.0        | Pinned Phosphor no longer compiles on Flutter 3.50 (`IconData` is final) |
| 2026-12-10 | Seed follows Part A Step 7 prices and e-waste          | Part A owner checklist is authoritative over §6.12 for demo data |
| 2026-12-10 | Live project keeps email confirmation on for now       | Dashboard access unavailable; the three demo users are pre-confirmed and the app shows the confirmation message |
| 2026-12-21 | Phase 0: add `admin_users` allowlist + hidden in-app Kabariwala review console with audit log; keep `profiles` free of an admin role | Improves approval UX without creating a client-writable privilege-escalation path; RPC-only writes, mandatory reasons, row locks and audit rows preserve server authority |
| 2026-12-21 | Keep email confirmation enabled; add in-app 6-digit OTP verification + `smartkabari://auth-callback` deep-link fallback, password reset and pending-screen auto-detect | Removes reliance on the broken `localhost:3000` redirect and gives clear verified/check-inbox UX; Realtime profile updates detect approval without manual refresh |
| 2026-12-21 | Phases 1–3: add migration `0013_platform_enablers.sql` — saved addresses, in-app notification feed with DB triggers + Realtime, support requests and account-deletion workflow — with owner-only RLS and RPC-only writes | Adds the next most valuable customer/collector flows while keeping the security model unchanged: new tables are SELECT-only for authenticated clients, every write is a `SECURITY DEFINER` RPC with fixed `search_path`, and notifications are generated by triggers so clients cannot forge them |
| 2026-12-21 | Phase 4: onboarding (welcome + role walkthroughs), local settings (theme + alert preferences), activity center, offline banner/reconnect bus, saved-address reuse, receipt copy/share, collector sort/new badge, earnings summaries, profile links/stats, and accessibility polish (step semantics, live regions, retry only when retryable, 200% text-scale tests) | Makes the app feel complete without changing server authority; device-local settings avoid new backend scope, and the a11y pass fixes real issues found by tests (weigh step labels, non-retryable retry buttons, late-loading profile/auth during navigation) |
| 2026-12-21 | Phase 5: defer optional extras — weigh proof photos, ratings, phone-number OTP; no push notifications and no Urdu/RTL in v1.1 | Keeps the release focused and truthful: in-app notifications + local alert switches ship now, while features that need paid storage/providers or extra review wait for a later decision |
| 2026-12-21 | Phase 6: release `v1.1.0+2` after passing tests, clean `flutter analyze`, live audit 9/9, RPC smoke 31/31, E2E 51/51, race test pass, and a debug APK build; Supabase Dashboard email-template/redirect steps remain an operator follow-up | Documents verified evidence and separates what was proven (live API/DB + widget tests) from what still needs an Android device (new-screen screenshots, TalkBack, 200% device pass) |
| 2026-12-21 | Free-plan auth: make the app link-first (confirmation + recovery links opened on the same phone via `smartkabari://auth-callback`); move 6-digit code fields behind `--dart-define=AUTH_EMAIL_OTP=true` (`AuthConfig.emailOtpEnabled`); add `RecoveryAwarePkceStorage` so cold-start recovery links open `/reset-password` | Free projects created on/after 2026-06-03 using the built-in mailer cannot edit auth email templates (locked to link-only defaults) and the built-in mailer only reaches team addresses (max 2/hour). Link-first matches what Supabase actually sends; custom SMTP / Send Email hook (free) unlocks `{{ .Token }}` templates and real delivery, at which point the flag re-enables code entry |
| 2026-12-21 | Production prep: branded adaptive/legacy launcher icons (Kraft Ledger moss/paper "SK" slip), optional release signing via git-ignored `android/key.properties` (falls back to debug signing), README/spec free-plan notes | A release APK should not ship with the default Flutter icon or rely on an unconfigured signing step; keeping secrets out of Git preserves the repository's security contract |
| 2026-12-23 | Release `v1.2.0+3`: publishes the Kraft Ledger 2.0 redesign (profile pictures, 78-material catalogue, 271-area picker, launcher icon and splash); operator applied migrations `0014`–`0016` and the expanded seed and ran the 10-check audit | Release commit built after 332 passing tests and a clean `flutter analyze`; device pass pending |

New decisions are appended here by Sajid with date, decision and reason.

### 13.5 References

- Flutter: https://docs.flutter.dev
- Supabase Flutter: https://supabase.com/docs/reference/dart/introduction
- Supabase RLS: https://supabase.com/docs/guides/database/postgres/row-level-security
- Postgres functions: https://supabase.com/docs/guides/database/functions
- Riverpod: https://riverpod.dev
- go_router: https://pub.dev/packages/go_router
- Fraunces, Inter Tight, IBM Plex Mono: Google Fonts (SIL Open Font License)
- Phosphor Icons: https://phosphoricons.com

### 13.6 Release notes

**v1.2.0+3 (2026-12-23, published on GitHub Releases; device pass pending)**

- Kraft Ledger 2.0 redesign: palette and assets anchored to the SmartKabari
  logo (forest, leaf, lime), refreshed shared widgets, logo emblem on Welcome,
  adaptive/legacy launcher icon and Android 12+ splash, six Home quick-action
  tiles. The Kraft Ledger identity is kept; the automatic `Kraft Ledger 2.0`
  tokens replace the moss/ochre palette.
- Profile pictures: migration `0014` adds `profiles.avatar_path` /
  `avatar_updated_at`, a private `avatars` bucket (2 MB, jpeg/png/webp) with
  owner-folder `storage.objects` policies, `set_my_avatar` / `clear_my_avatar`
  RPCs, and one-hour signed URLs in the app; removing a photo restores initials.
- Catalogue expansion: migration `0015` widens the category check to 10
  categories (adds textile, rubber, battery, organic, construction), upserts
  78 materials and appends one reference price per material where none exists;
  the Battery category shows a safety banner.
- Area picker: migration `0016` widens the area limit to 2–64 characters and
  recreates `create_booking`, `update_my_profile` and `save_saved_address`; the
  app offers 271 searchable Islamabad areas in six groups plus typed "Other".
- Verification: `dart format` clean; `flutter analyze` no issues; 332 tests
  pass across 43 files; signed release APK `SmartKabari-v1.2.0.apk` built from
  `main` and published as release `v1.2.0`, version `1.2.0+3` (versionCode 3).
- Live project: the operator applied migrations `0014`–`0016`, the updated
  `supabase/seed.sql` (78 materials across 10 categories) and ran the 10-check
  `supabase/tests/security_audit.sql` on 23 December 2026 (operator-reported;
  output not archived in the repository).
- Pending: on-device pass of report §12.11 (22 rows) and screenshots for the
  redesigned screens; the scripted live API suites still date from the
  `v1.1.0` schema.

**v1.1.0+2 (2026-12-21, source-complete; release pass pending an Android device)**

- Auth: email confirmation stays on; link-first confirmation and recovery via
  `smartkabari://auth-callback` (cold-start recovery opens `/reset-password`),
  resend email with 60 s cooldown, "I've opened the link" re-check, optional
  6-digit code entry behind `--dart-define=AUTH_EMAIL_OTP=true` (for projects
  with custom SMTP and `{{ .Token }}` templates), verified banner, pending
  approval refresh on pull/resume/Realtime, suspended state with status
  reason.
- Release prep: branded launcher icons (legacy + adaptive), optional release
  signing via git-ignored `android/key.properties` (example committed),
  version `1.1.0+2`.
- Hidden Admin Review console (`/admin`) behind the `admin_users` allowlist and
  server `is_admin()` checks; approve/reject/suspend/reactivate with mandatory
  reasons, row locks and audit log.
- Migration `0013`: saved addresses, notification feed + triggers + Realtime,
  support requests, account-deletion request/cancel, admin support RPCs.
- Customer: saved-address reuse in request pickup, pickups search, itemized
  receipt copy/share, material detail next-step guidance and non-retryable
  error handling.
- Collector: jobs sort + NEW badge, job detail next-step note, weigh
  estimated-weight warning and step semantics, earnings summary cards, period
  filters, slip search, day grouping and receipt links, profile collector
  summary and deletion badge.
- Shared: welcome + role walkthroughs, activity center and bell badge, Help &
  FAQ, legal pages, support form/history, account-deletion request/cancel,
  theme and alert preference settings (device-local; no push), offline banner
  with reconnect refresh, profile link tiles.
- Verification: `flutter analyze` clean; 288 unit/widget tests passing across
  36 test files; live security audit 9/9, RPC smoke 31/31, E2E matrix 51/51,
  race test pass; Android debug and release APK builds. Pending: Supabase
  Dashboard Redirect URL/Site URL/custom SMTP settings for outside users, and
  device-level screenshot/TalkBack/200% pass for new screens.

**v1.0.0 (2026-12-21, tagged)**

- Initial release: the complete two-role pickup loop, server-authoritative
  money (paisa/grams integers, RPC-only writes, RLS + SELECT-only grants),
  Kraft Ledger design, light/dark/TalkBack/200% checks, release APK attached.
- Known deviations: Material icons replace `phosphor_flutter`; seed follows
  Part A Step 7 prices; email confirmation enabled on the live project.

---

**End of master specification.** Part guides: `01_PART_A_SAJIDULLAH.md`, `02_PART_B_NOUMAN.md`, `03_PART_C_HASNAIN.md`.
