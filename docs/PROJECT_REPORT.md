# SmartKabari — Project Report

**A Transparent Scrap Pickup Ledger for Islamabad**

| | |
|---|---|
| **Course** | Mobile App Development |
| **Programme** | BS Computer Science — FOC/BSCS/F23-B (7th Semester) |
| **Course Instructor** | Dr. M. Adeel |
| **Semester** | FALL 2026 |
| **Due Date** | 21-12-2026 |
| **Project** | SmartKabari — Android application for transparent household and shop scrap pickups |
| **Version documented** | `v1.2.0+3` (release tag `v1.2.0`, versionName `1.2.0`, versionCode `3`) |
| **Revision** | `v1.2.0` — the `v1.1.0` release plus the **Kraft Ledger 2.0** UI redesign and feature expansion; migrations `0014`–`0016`, the expanded 78-material seed and the 10-check audit were applied/run on the live Supabase project by the operator on 23 December 2026 |
| **Report date** | 23 December 2026 |
| **Repository** | `https://github.com/sajidullahkhan08/SmartKabari` |
| **Release** | `https://github.com/sajidullahkhan08/SmartKabari/releases/tag/v1.2.0` |
| **Stack** | Flutter · Dart · Riverpod · go_router · Supabase (PostgreSQL, Auth, Realtime, PostgREST) |

### Group Members

| Roll No. | Name | Primary Role |
|---|---|---|
| **4995-FOC/BSCS/F23-B** | **Sajidullah Khan** | Team Lead — foundation, design system, database, auth, routing, booking detail/confirm, integration, release |
| **4968-FOC/BSCS/F23-B** | **Muhammad Nouman Rana** | Customer path — catalogue, material detail, estimate, request pickup, pickups history, receipt, profile |
| **4980-FOC/BSCS/F23-B** | **Hasnain Ahmed** | Collector (kabariwala) workspace — open jobs, atomic accept, active jobs, trip start, weighing, earnings, profile |

> This report is written against the actual repository state on `main` — the `v1.2.0` release (tag `v1.2.0`), which contains the `v1.1.0` release commit `07b7925` and the Kraft Ledger 2.0 redesign at commit `4d73fe8` — with all 16 migrations in the repository. Every count, route, table, RPC, test figure and artifact hash in this document was taken from the repository and the live verification records it contains. Live verification evidence (security audit, RPC smoke, end-to-end matrix and admin probes) was gathered against the live project in its `v1.1.0` state: migrations `0001`–`0013` applied and the eight-material seed. Migrations `0014`–`0016`, the expanded seed and the updated 10-check audit were applied/run on the live project by the operator on 23 December 2026 (operator-reported; the audit output is not archived in the repository and the live API suites have not been re-run against the expanded schema) (§15.2, §16.3).

---

## Abstract

In Pakistani cities, households and small shops sell recyclable scrap through informal channels. The seller usually does not know the day's rate, has no written record of weight, and is paid an amount that cannot be reconstructed afterwards. Collectors, in turn, waste trips on requests that are not ready and have no reliable queue of nearby work.

**SmartKabari** is an Android application that makes the scrap pickup transaction *legible* for both sides. A customer sees admin-published reference prices per material, estimates value, and books a pickup slot with approximate weights. An approved collector sees only the area and size of the request — never the customer's name, phone number or street address — and **atomically accepts** it. The collector records the actual weights at pickup; the server calculates every line total and the final amount from the **price snapshot taken when the booking was created**. The customer reviews the breakdown and confirms the cash payment, which records a single transaction and generates a numbered receipt (`SKR-YYMMDD-####`). Both parties keep a permanent history.

The system is built as a Flutter application talking directly to Supabase. There is no custom API server: **the PostgreSQL database is the backend**. All writes go through `SECURITY DEFINER` server functions, all reads are filtered by Row Level Security, all money is stored as integer paisa and all weight as integer grams. The interface follows a custom design system called **Kraft Ledger** — warm paper, dark ink, a single moss-green action colour, ochre stamps, mono numerals and perforated weigh slips — rather than default Material styling.

The delivered `v1.1.0` release covers the complete two-role pickup loop plus a hidden admin review console, in-app notifications, saved addresses, support and account-deletion workflows, onboarding, local settings, help and legal pages, offline awareness, and a free-plan-compatible link-first authentication flow. It is backed by 13 SQL migrations, 288 passing automated tests across 36 test files, a clean `flutter analyze`, a 9/9 security audit, a 31/31 RPC smoke suite, a 51/51 end-to-end matrix, a concurrency race test, 32/32 admin authorisation probes, and a signed release APK (`SmartKabari-v1.1.0.apk`).

After `v1.1.0`, the app received a **Kraft Ledger 2.0** redesign: a logo-anchored palette (forest, leaf and lime) with logo-derived brand assets, launcher icons and an Android 12+ splash; a refreshed library of shared widgets and restyled screens; profile pictures stored in a private Storage bucket and read through one-hour signed URLs; an expanded catalogue of 78 materials across 10 categories with safety guidance; and a searchable picker of 271 Islamabad areas with typed "Other" entry limited to 2–64 characters. The redesign is backed by three new migrations (16 SQL migrations in total) and brings the automated suite to 332 passing tests across 43 test files. The three migrations, the expanded seed and the updated 10-check audit were applied/run on the live project by the operator on 23 December 2026, and the work is published as release `v1.2.0` (`SmartKabari-v1.2.0.apk`, version `1.2.0+3`).

---

## Table of Contents

- [Abstract](#abstract)
- [1. Introduction](#1-introduction)
  - [1.1 Background](#11-background)
  - [1.2 Project Overview](#12-project-overview)
  - [1.3 Course Context and Objectives](#13-course-context-and-objectives)
  - [1.4 Why This Project Matters](#14-why-this-project-matters)
- [2. Problem Statement](#2-problem-statement)
  - [2.1 The Current Informal Scrap Process](#21-the-current-informal-scrap-process)
  - [2.2 Pain Points by Stakeholder](#22-pain-points-by-stakeholder)
  - [2.3 Formal Problem Statement](#23-formal-problem-statement)
  - [2.4 Why Existing Tools Do Not Solve It](#24-why-existing-tools-do-not-solve-it)
- [3. Proposed Solution](#3-proposed-solution)
  - [3.1 Solution Overview](#31-solution-overview)
  - [3.2 How SmartKabari Solves Each Problem](#32-how-smartkabari-solves-each-problem)
  - [3.3 Design Principles](#33-design-principles)
  - [3.4 The Primary Demo Narrative](#34-the-primary-demo-narrative)
  - [3.5 Success Criteria](#35-success-criteria)
- [4. Scope](#4-scope)
  - [4.1 In Scope](#41-in-scope)
  - [4.2 Out of Scope](#42-out-of-scope)
  - [4.3 Constraints and Assumptions](#43-constraints-and-assumptions)
- [5. Software Requirements Specification (SRS)](#5-software-requirements-specification-srs)
  - [5.1 Stakeholders and Personas](#51-stakeholders-and-personas)
  - [5.2 Functional Requirements](#52-functional-requirements)
  - [5.3 Functional Requirements Added in v1.1.0](#53-functional-requirements-added-in-v110)
  - [5.4 Non-Functional Requirements](#54-non-functional-requirements)
  - [5.5 Business Rules and Validation](#55-business-rules-and-validation)
  - [5.6 Error Taxonomy](#56-error-taxonomy)
  - [5.7 Use Cases](#57-use-cases)
- [6. System Architecture](#6-system-architecture)
  - [6.1 Architectural Overview](#61-architectural-overview)
  - [6.2 Technology Stack](#62-technology-stack)
  - [6.3 Layered Architecture](#63-layered-architecture)
  - [6.4 Repository Structure](#64-repository-structure)
  - [6.5 State Management](#65-state-management)
  - [6.6 Routing and Navigation Guards](#66-routing-and-navigation-guards)
  - [6.7 Data Access Rules](#67-data-access-rules)
  - [6.8 Security Architecture](#68-security-architecture)
  - [6.9 Free-Plan Link-First Authentication Architecture](#69-free-plan-link-first-authentication-architecture)
  - [6.10 Offline and Failure Behaviour](#610-offline-and-failure-behaviour)
  - [6.11 Configuration and Environments](#611-configuration-and-environments)
- [7. Database Design](#7-database-design)
  - [7.1 Design Conventions](#71-design-conventions)
  - [7.2 Entity–Relationship Diagram](#72-entityrelationship-diagram)
  - [7.3 Enumerated Types](#73-enumerated-types)
  - [7.4 Tables](#74-tables)
  - [7.5 Indexes](#75-indexes)
  - [7.6 Views](#76-views)
  - [7.7 Server Functions (RPCs)](#77-server-functions-rpcs)
  - [7.8 Booking State Machine](#78-booking-state-machine)
  - [7.9 Concurrency and Idempotency](#79-concurrency-and-idempotency)
  - [7.10 Row Level Security](#710-row-level-security)
  - [7.11 Grants Model](#711-grants-model)
  - [7.12 Triggers, Notifications and Realtime](#712-triggers-notifications-and-realtime)
  - [7.13 Migrations](#713-migrations)
  - [7.14 Seed Data](#714-seed-data)
  - [7.15 Money, Weight and Rounding Rules](#715-money-weight-and-rounding-rules)
  - [7.16 Privacy and Retention](#716-privacy-and-retention)
  - [7.17 Security Audit](#717-security-audit)
- [8. UI/UX Design](#8-uiux-design)
  - [8.1 Design Concept — Kraft Ledger](#81-design-concept--kraft-ledger)
  - [8.2 Design Tokens](#82-design-tokens)
  - [8.3 Typography and Fonts](#83-typography-and-fonts)
  - [8.4 Component Library](#84-component-library)
  - [8.5 Information Architecture](#85-information-architecture)
  - [8.6 Navigation and Shells](#86-navigation-and-shells)
  - [8.7 Accessibility](#87-accessibility)
  - [8.8 Motion and Feedback](#88-motion-and-feedback)
  - [8.9 Dark Mode](#89-dark-mode)
  - [8.10 Copy and Voice](#810-copy-and-voice)
  - [8.11 Branding and Launcher Icon](#811-branding-and-launcher-icon)
  - [8.12 Screenshots and Visual Evidence](#812-screenshots-and-visual-evidence)
- [9. Screen-by-Screen Documentation](#9-screen-by-screen-documentation)
  - [9.1 Screen Index and Ownership](#91-screen-index-and-ownership)
  - [9.2 Onboarding and Authentication Screens](#92-onboarding-and-authentication-screens)
  - [9.3 Customer Screens](#93-customer-screens)
  - [9.4 Collector Screens](#94-collector-screens)
  - [9.5 Shared, Support and Admin Screens](#95-shared-support-and-admin-screens)
- [10. Core Features Documentation](#10-core-features-documentation)
  - [10.1 Feature Overview](#101-feature-overview)
  - [10.2 Authentication and Email Verification](#102-authentication-and-email-verification)
  - [10.3 Collector Approval and Admin Review](#103-collector-approval-and-admin-review)
  - [10.4 Catalogue and Reference Pricing](#104-catalogue-and-reference-pricing)
  - [10.5 Estimate Calculator](#105-estimate-calculator)
  - [10.6 Pickup Request](#106-pickup-request)
  - [10.7 Open Jobs and Atomic Accept](#107-open-jobs-and-atomic-accept)
  - [10.8 Active Jobs, Trip Start and Weighing](#108-active-jobs-trip-start-and-weighing)
  - [10.9 Confirmation, Receipt and Earnings](#109-confirmation-receipt-and-earnings)
  - [10.10 Realtime Updates, Activity Feed and Notifications](#1010-realtime-updates-activity-feed-and-notifications)
  - [10.11 Saved Addresses](#1011-saved-addresses)
  - [10.12 Support and Account Deletion](#1012-support-and-account-deletion)
  - [10.13 Onboarding, Settings and Preferences](#1013-onboarding-settings-and-preferences)
  - [10.14 Offline Handling and Error Mapping](#1014-offline-handling-and-error-mapping)
  - [10.15 Accessibility and Inclusion](#1015-accessibility-and-inclusion)
  - [10.16 Feature Traceability Matrix](#1016-feature-traceability-matrix)
- [11. Implementation Details](#11-implementation-details)
  - [11.1 Codebase Statistics](#111-codebase-statistics)
  - [11.2 Domain Layer](#112-domain-layer)
  - [11.3 Data Layer and Repositories](#113-data-layer-and-repositories)
  - [11.4 Dependency Injection and Providers](#114-dependency-injection-and-providers)
  - [11.5 Application Controllers](#115-application-controllers)
  - [11.6 Formatting, Validators and Pricing Code](#116-formatting-validators-and-pricing-code)
  - [11.7 Theme Implementation](#117-theme-implementation)
  - [11.8 Shared Widgets Implementation](#118-shared-widgets-implementation)
  - [11.9 Auth Deep-Link and Recovery Implementation](#119-auth-deep-link-and-recovery-implementation)
  - [11.10 Local Storage](#1110-local-storage)
  - [11.11 Platform Integration](#1111-platform-integration)
  - [11.12 Error Handling Implementation](#1112-error-handling-implementation)
  - [11.13 Notable Implementation Fixes](#1113-notable-implementation-fixes)
- [12. Testing and Verification](#12-testing-and-verification)
  - [12.1 Testing Strategy](#121-testing-strategy)
  - [12.2 Automated Test Inventory](#122-automated-test-inventory)
  - [12.3 Test Doubles (Fakes)](#123-test-doubles-fakes)
  - [12.4 Static Analysis and Formatting](#124-static-analysis-and-formatting)
  - [12.5 Database Security Audit](#125-database-security-audit)
  - [12.6 Live API Verification](#126-live-api-verification)
  - [12.7 Concurrency Test](#127-concurrency-test)
  - [12.8 Admin Authorisation Probes](#128-admin-authorisation-probes)
  - [12.9 Device-Level Verification (v1.0.0)](#129-device-level-verification-v100)
  - [12.10 v1.1.0 Release Build Verification](#1210-v110-release-build-verification)
  - [12.11 Verification Gaps and Manual Checklist](#1211-verification-gaps-and-manual-checklist)
  - [12.12 How to Reproduce Verification](#1212-how-to-reproduce-verification)
- [13. Project Work Division](#13-project-work-division)
  - [13.1 Team and Roles](#131-team-and-roles)
  - [13.2 Responsibility Matrix (RACI)](#132-responsibility-matrix-raci)
  - [13.3 File Ownership](#133-file-ownership)
  - [13.4 Sajidullah Khan — Team Lead](#134-sajidullah-khan--team-lead)
  - [13.5 Muhammad Nouman Rana](#135-muhammad-nouman-rana)
  - [13.6 Hasnain Ahmed](#136-hasnain-ahmed)
  - [13.7 Contribution Summary by Feature and Screen](#137-contribution-summary-by-feature-and-screen)
  - [13.8 Shared Responsibilities](#138-shared-responsibilities)
- [14. Project Management and Git Workflow](#14-project-management-and-git-workflow)
  - [14.1 Development Process](#141-development-process)
  - [14.2 Branching and Pull Requests](#142-branching-and-pull-requests)
  - [14.3 Commit History and Milestones](#143-commit-history-and-milestones)
  - [14.4 Continuous Integration](#144-continuous-integration)
  - [14.5 Definition of Done and Review Checklist](#145-definition-of-done-and-review-checklist)
  - [14.6 Conflict Prevention Rules](#146-conflict-prevention-rules)
  - [14.7 Risk Management](#147-risk-management)
  - [14.8 Key Engineering Decisions](#148-key-engineering-decisions)
  - [14.9 Phase Plan (Phases 0–6)](#149-phase-plan-phases-06)
- [15. Deployment, Build and Release](#15-deployment-build-and-release)
  - [15.1 Prerequisites](#151-prerequisites)
  - [15.2 Supabase Project Setup](#152-supabase-project-setup)
  - [15.3 Local Configuration](#153-local-configuration)
  - [15.4 Auth Dashboard Configuration](#154-auth-dashboard-configuration)
  - [15.5 Admin Allowlist Setup](#155-admin-allowlist-setup)
  - [15.6 Running the App](#156-running-the-app)
  - [15.7 Release Signing](#157-release-signing)
  - [15.8 Building the Release APK](#158-building-the-release-apk)
  - [15.9 Release Artifact — v1.2.0](#159-release-artifact---v120-current)
  - [15.10 Earlier Release — v1.0.0](#1510-earlier-release---v100)
  - [15.11 GitHub Release](#1511-github-release)
  - [15.12 Demo Accounts and Operator Tasks](#1512-demo-accounts-and-operator-tasks)
  - [15.13 Troubleshooting](#1513-troubleshooting)
- [16. Limitations and Future Work](#16-limitations-and-future-work)
  - [16.1 Current Limitations](#161-current-limitations)
  - [16.2 Known Deviations from the Master Specification](#162-known-deviations-from-the-master-specification)
  - [16.3 Operator Follow-Ups](#163-operator-follow-ups)
  - [16.4 Future Work](#164-future-work)
- [17. Conclusion](#17-conclusion)
- [18. References](#18-references)
- [Appendix A — Route Reference](#appendix-a---route-reference)
- [Appendix B — RPC Reference](#appendix-b---rpc-reference)
- [Appendix C — Test File Inventory](#appendix-c---test-file-inventory)
- [Appendix D — Decision Log Summary](#appendix-d---decision-log-summary)
- [Appendix E — Screenshot Index](#appendix-e---screenshot-index)
- [Appendix F — Glossary](#appendix-f---glossary)

---

## 1. Introduction

### 1.1 Background

Recycling in Pakistani cities depends on an informal network of scrap collectors, commonly called *kabariwalas*. Households, shops and small offices accumulate paper, cardboard, plastic bottles, scrap metal, glass and electronic waste, and sell it every few weeks or months to a collector who arrives on a pickup or rickshaw.

The transaction is almost entirely verbal:

- The seller asks "what is paper going for today?" and receives a number that cannot be verified.
- The collector weighs the material on a scale the seller cannot read or record.
- The amount paid is calculated mentally or on a calculator, with no written slip.
- If the seller later believes the weight or rate was wrong, there is no record to check.

At the same time, collectors rely on word of mouth and repeated visits. They cannot see which nearby households actually have material ready, how large the load is, or what it is likely to be worth before travelling.

### 1.2 Project Overview

SmartKabari is an Android application built with Flutter and Supabase that digitises this transaction for one city (Islamabad) and two roles:

- **Customer** — a household or shop selling scrap.
- **Collector (kabariwala)** — a scrap collector who picks up and pays cash on site.

A third actor, the **operator**, manages reference prices and the admin allowlist through SQL, and reviews kabariwala accounts through a hidden in-app Admin Review console. There is deliberately no "admin" role in the user profile table, so an ordinary client can never escalate itself to admin.

The product is intentionally small and honest: **one complete loop, done properly** — published reference rates → estimate → pickup request → atomic collector acceptance → actual weighing → server-calculated total → customer confirmation → numbered receipt and earnings history — rather than many half-finished features.

### 1.3 Course Context and Objectives

The project was built for the **Mobile App Development** course. It was designed to demonstrate, in a ten-minute demo and a viva, the following engineering outcomes:

1. A real relational database schema with constraints, indexes, enums and views.
2. Server-side authorisation using Row Level Security, and server-side money calculations that a tampered client cannot bypass.
3. Concurrency safety — two collectors racing for the same pickup must produce exactly one winner.
4. A coherent, custom design system with accessible light and dark themes, not a default Material template.
5. A collaborative Git workflow with three contributors, reviewed pull requests, CI checks and a documented definition of done.
6. A complete, installable release artifact with honest documentation of what is verified and what remains.

### 1.4 Why This Project Matters

Even as a course project, SmartKabari addresses a real information asymmetry. The seller's core question — *"is this a fair price for what I actually handed over?"* — is answered by four visible artifacts: a published reference rate, a price snapshot locked at booking, a server-computed final total based on actual weights, and a numbered cash receipt. The collector gains a queue of requests that are ready, with area, weight and expected value visible before committing to a trip, while customer identity stays private until acceptance.

---

## 2. Problem Statement

### 2.1 The Current Informal Scrap Process

A typical scrap sale today looks like this:

1. Scrap accumulates at home or in a shop for weeks.
2. The seller calls or waits for a local kabariwala. Rates differ from collector to collector and change without notice.
3. The collector arrives, often without knowing whether the material is ready or how much there is.
4. Material is weighed informally. The seller may not see the scale clearly and keeps no record.
5. A price is quoted based on an unstated rate; the amount is paid in cash.
6. No slip, receipt or history is kept by either side.

### 2.2 Pain Points by Stakeholder

| Stakeholder | Pain point | Consequence |
|---|---|---|
| Customer (seller) | Does not know today's reference rate | Cannot judge whether the offer is fair |
| Customer | No written record of weight | Disputes cannot be resolved; trust depends on the individual |
| Customer | Cannot see when a collector will arrive or who is assigned | No certainty or accountability |
| Collector | No reliable queue of nearby, ready pickups | Wasted trips and idle time |
| Collector | No size or value estimate before travelling | Inefficient choice of jobs |
| Collector | Manual total calculation | Arithmetic errors and arguments on site |
| Operator / system | No auditable record of accounts or prices | Hard to verify collectors or keep rates consistent |

### 2.3 Formal Problem Statement

> In Islamabad's informal scrap sector, sellers lack transparent pricing and verifiable records of weight and payment, while collectors lack a trustworthy queue of ready pickups. There is no lightweight digital system that (a) publishes reference rates, (b) matches a booked pickup with an approved collector without exposing private customer details beforehand, (c) records actual weights and computes totals in a way that neither party can tamper with, and (d) leaves both parties with a permanent, numbered record of the transaction.

### 2.4 Why Existing Tools Do Not Solve It

- **Phone and messaging apps** carry no price reference, no structured booking slot, no weight record and no receipt.
- **Generic marketplaces** are built for new goods or bulk recycling deals, not doorstep cash pickups with weighed material.
- **A simple form or spreadsheet** cannot enforce role authorisation, prevent double-acceptance of one job, or stop a client from editing the amount it reports.
- **Paid delivery or fintech platforms** add cost and complexity unrelated to the course scope and the real problem.

The gap is therefore not "an app that lists scrap" but **a trustworthy ledger** for a small, cash-based, two-party transaction.

---

## 3. Proposed Solution

### 3.1 Solution Overview

SmartKabari is a two-role Android app backed by Supabase. The complete loop, as implemented and shipped in `v1.1.0`, works as follows:

1. **Published reference prices.** Materials and their current per-kg rates are stored as an append-only price history. The catalogue reads the view `material_current_prices`, which returns each active material with its latest effective price.
2. **Estimate.** The customer adds up to eight materials with approximate weights and sees a clearly labelled estimate. Nothing is written to the database.
3. **Pickup request.** The customer enters a pickup address, area, city, date (today to +14 days) and one of three time windows, with optional notes, and submits. The server function `create_booking` validates the input, snapshots the current price for every item into the booking, computes the estimated total and returns the new booking id. The booking receives a slip number (`SK-YYMMDD-####`).
4. **Open jobs and atomic accept.** Approved collectors see a reduced, PII-free projection of requested bookings (area, city, date, slot, item count, total weight, estimated value). A collector accepts through `accept_booking`, which performs a single conditional `UPDATE … WHERE status = 'requested' AND collector_id IS NULL`. Exactly one concurrent caller can win; the loser receives `BOOKING_ALREADY_TAKEN`.
5. **Trip and weighing.** The assigned collector starts the trip (`accepted → in_progress`) and records the actual weight in grams for every booked material (zero allowed when an item was not handed over). The server function `submit_weights` checks that the submitted material set exactly matches the booking, computes each line total with integer arithmetic from the locked snapshot price, sums the final total, and moves the booking to `weighed`.
6. **Confirmation, receipt and earnings.** The customer reviews the actual weights and server total, then confirms the cash payment (`confirm_booking`). This sets the booking to `completed` and inserts exactly one row in `transactions` with a unique receipt number (`SKR-YYMMDD-####`). The customer keeps the receipt in Pickups; the collector sees the amount in Earnings.
7. **Permanent history.** Both parties can revisit past pickups. Completed and cancelled bookings are terminal; there is no un-cancel or re-open.

Around this core loop, `v1.1.0` adds the surrounding product features a real user needs: link-first email verification and password recovery, a pending-approval screen that updates in realtime, a hidden admin review console with an audit log, an in-app notification feed, saved addresses, support requests and account deletion, onboarding, local theme and alert preferences, help and legal pages, and offline awareness.

### 3.2 How SmartKabari Solves Each Problem

| Original problem | SmartKabari mechanism |
|---|---|
| Seller does not know today's rate | `material_current_prices` view + catalogue and material-detail screens with "updated … ago" |
| Estimate may be mistaken for a final offer | Estimate is local only and always labelled as an estimate; the final total is computed by the server after weighing |
| Price changes between booking and pickup | `create_booking` snapshots `price_per_kg_paisa` into every `booking_items` row; later rate changes never alter an existing booking |
| Collector travels without knowing the load | Open jobs show area, city, date, slot, item count, total kg and estimated value |
| Customer privacy before acceptance | `list_open_jobs` and `get_open_job` never return customer name, phone, address, notes or customer id |
| Two collectors accepting the same job | Single conditional `UPDATE` in `accept_booking`; loser receives a specific, user-readable error |
| Disputed weights or totals | Weights are recorded by the collector and totals are calculated in Postgres from the snapshot; the client never sends a total |
| No proof of payment | `confirm_booking` creates one transaction with a unique receipt number and the customer keeps a shareable receipt |
| Manual arithmetic errors | Integer paisa and integer grams with half-up rounding implemented identically in SQL and Dart |
| Untrusted clients | No write grants to tables; every mutation is a `SECURITY DEFINER` RPC that re-checks caller, role and state; RLS on every table |
| Unverified collectors | Collectors start as `pending`, cannot accept jobs, and are approved or rejected by an admin with a mandatory reason and an audit entry |
| No history for either side | RLS-scoped booking and transaction history for customer and collector; earnings ledger grouped by day with totals |
| Missing updates | Booking and notification rows stream through Supabase Realtime; pull-to-refresh, resume and reconnect also refresh |

### 3.3 Design Principles

The following principles governed every decision in the project:

1. **The server is the source of truth.** The client sends only user intent (address, area, city, date, slot, notes, material ids, grams). It never sends totals, prices, roles, statuses, `collector_id` values or timestamps the server should own.
2. **No direct table writes.** Clients have `SELECT`-only grants. Every write is an RPC with a fixed `search_path`, explicit caller checks and business error codes.
3. **Defence in depth.** RLS protects reads row by row; grants restrict privilege; RPCs re-verify everything.
4. **Exact arithmetic.** Money is integer paisa, weight is integer grams, and rounding is half-up with `(grams * price + 500) / 1000`.
5. **Privacy by data minimisation.** Profiles store name, phone, city and area — never an address. The street address lives on the booking and is visible only to the customer and the assigned collector. No analytics, ads or crash SDKs.
6. **One complete loop.** Optional extras that need paid storage, external providers or significant new scope were deliberately deferred (weigh proof photos, ratings, phone OTP, push notifications, Urdu/RTL, an admin screen for support tickets).
7. **A designed product, not a template.** The Kraft Ledger design system defines colours, type, components, motion and copy.
8. **Honest documentation.** Verified facts, known gaps and deviations are recorded rather than hidden.

### 3.4 The Primary Demo Narrative

**Ayesha** (customer, G-11) has 10 kg newspaper, 5 kg plastic bottles and 2 kg aluminium. **Rashid** (collector, I-8) is active in the same city.

1. Ayesha signs in and opens **Materials & rates**: paper Rs 30/kg, plastic Rs 60/kg, aluminium Rs 320/kg.
2. She enters 10 kg + 5 kg + 2 kg and sees an estimate of **Rs 1,240**.
3. She requests a pickup for tomorrow morning at her address. The booking is created and receives a slip number.
4. Rashid opens **Jobs**, sees "G-11 · 17 kg · ~Rs 1,240" with no name or address, and accepts.
5. Ayesha's booking screen flips to "Kabariwala assigned" in realtime.
6. Rashid starts the trip and weighs: paper 9.6 kg, plastic 4.9 kg, aluminium 1.8 kg.
7. The server computes **approximately Rs 1,158** from the price snapshot and returns it to both sides: paper 9,600 g × Rs 30 = Rs 288.00; plastic 4,900 g × Rs 60 = Rs 294.00; aluminium 1,800 g × Rs 320 = Rs 576.00; total **Rs 1,158.00** (115,800 paisa).
8. Ayesha confirms cash payment; receipt `SKR-…` appears in **Pickups** and the amount appears in Rashid's **Earnings**.

The demo also shows a **failed race**: two collectors open the same job; the second accept shows "Another kabariwala took this one." and the list refreshes, proving the atomic claim.

### 3.5 Success Criteria

These are the v1 success criteria from the master specification, with the evidence that exists in the repository:

| # | Criterion | Evidence in this project |
|---|---|---|
| S1 | End-to-end loop with a customer and a collector | Full live loop driven through the UI on the installed `v1.0.0` APK (receipt `SKR-261221-0005`, server total 3,000 paisa); the same loop re-verified against the live API in the 51/51 end-to-end matrix |
| S2 | Totals match a hand calculation to the paisa | Unit tests for `Pricing.lineTotalPaisa`; SQL tests; live E2E total checks |
| S3 | Two simultaneous accepts produce exactly one winner | Race test: one HTTP 204 winner, one HTTP 400 `BOOKING_ALREADY_TAKEN`, exactly one stored collector |
| S4 | Customer B cannot read customer A's bookings through the API | 51/51 matrix includes cross-user isolation; RLS policies on every table |
| S5 | No write grants to `anon` or `authenticated` on business tables | `security_audit.sql` now runs 10 checks; the live run on 21 December 2026 passed 9/9 against migrations through `0013` (the 10-check script was run on the live project after `0014`–`0016` were applied on 23 December 2026, operator-reported) |
| S6 | `flutter analyze` clean and `flutter test` green | `dart format` clean, analyzer reports no issues, 332 tests pass across 43 files on `main` (288 across 36 files at the `v1.1.0` tag) |
| S7 | Design system applied; no hardcoded colours in feature screens | Kraft Ledger 2.0 tokens in `lib/core/theme/` and shared widgets, with palette and contrast assertions in `test/core/theme_test.dart` |
| S8 | APK builds | Signed release APKs built for `v1.1.0` and `v1.2.0` and attached to the GitHub releases |

---

---

## 4. Scope

### 4.1 In Scope

The delivered `v1.1.0` system includes the following capabilities:

| Area | Included in SmartKabari |
|---|---|
| Identity | Email/password sign-up and sign-in; role chosen at sign-up (Customer or Kabariwala); email confirmation; link-first verification and password recovery; optional 6-digit code entry behind a build flag; session restore on launch; sign-out |
| Account states | `pending` collectors held on a verification screen that updates automatically; `suspended` accounts blocked with a reason; active customers and collectors routed to their own shells |
| Catalogue | 78 seeded materials across 10 categories (paper, plastic, metal, glass, e-waste, textile, rubber, battery, organic, construction) with description, safety note and current reference price per kg; price age; search, category filters and sort; curated price strip on Home; material detail with accept/not-accept guidance and worked price examples |
| Estimate | Local integer-paisa calculator for 1–8 materials, 0.1–500 kg each, with a clear "estimate only" disclaimer; draft retained on the device |
| Request pickup | Address, area chosen from a searchable picker of 271 Islamabad areas (or typed "Other", 2–64 characters), city, date (today to +14 days), one of three time windows, optional notes, 1–8 materials; saved-address reuse; server-side validation, price snapshotting and estimated total |
| Assignment | PII-free list of open jobs for approved collectors; area filter and local sort; atomic accept; specific message for the losing collector |
| Execution | Active jobs list; start trip; weigh form prefilled from estimates with actual grams per material; server-calculated line totals and final total |
| Completion | Customer confirmation of cash payment; numbered cash receipt; receipt copy/share as text; "Book again" shortcut; earnings ledger with today/week/month/all totals, slip search, day grouping and receipt links |
| History | Customer pickups ledger with Active/Completed segments and slip search; collector active and completed history; realtime status changes |
| Profile | Profile picture (upload, change or remove; initials fallback); view and edit name, phone, area and city; role and account status immutable, shown as stamps; collector summary; settings and link tiles |
| Admin review | Hidden `/admin` console for allowlisted admins: review queue by pending/active/suspended, audit log, approve/reject/suspend/reactivate with a mandatory reason, row locks, self-action block and audit rows |
| Notifications | In-app activity feed generated by database triggers for booking and account events; unread badge; mark one/all read; live stream; role-aware navigation from a notification to the related pickup, receipt or active jobs |
| Saved addresses | Customer creates, edits and deletes labelled pickup addresses (maximum 10, unique label) and reuses them while requesting a pickup |
| Support and legal | Support request form with category, subject and message; history with statuses; account-deletion request and cancel workflow; Help & FAQ; Privacy Policy and Terms of Use pages |
| Onboarding and preferences | First-run Welcome screen; separate customer and collector walkthroughs; theme choice (system/light/dark); local alert-preference switches; all stored on the device |
| Resilience | Offline banner as a live region; automatic refresh on reconnect; manual retry; loaded read data kept visible when a refresh fails; writes never queued offline |
| Branding | Logo-derived emblem, adaptive and legacy launcher icons and an Android 12+ splash; forest/leaf/lime logo palette applied through the theme; `BrandMark` on Welcome; brand assets regenerated by `tools/generate_brand_assets.py` |
| Platform and quality | RLS on every table and Storage RLS on the private `avatars` bucket; RPC-only writes; Realtime; Kraft Ledger 2.0 light and dark themes; accessibility semantics, 48 dp targets and 200% text-scale support; CI workflow; signed release APK and GitHub release |

### 4.2 Out of Scope

The following were deliberately excluded from v1 / v1.1 and are not stubbed or promised:

- Business-to-recycler marketplace, bulk proposals and deals.
- Online payments or wallets; cash is recorded, not moved.
- A public web dashboard or general catalogue admin UI. Prices and the admin allowlist are managed in SQL. The hidden Admin Review console is limited to kabariwala approval and its audit log.
- Disputes workflow, live GPS tracking, maps, route planning or ETAs.
- Push notifications (FCM/APNs). Alert switches only store local preferences.
- Weigh proof photos and document uploads. (Profile pictures are supported through migration `0014`; they are the only image upload.)
- Ratings and reviews, chat, CO₂/impact analytics.
- Phone-number OTP authentication.
- Urdu localisation and right-to-left layouts.
- Multi-city operation (the city field defaults to Islamabad).
- Offline write queue.
- iOS, web and desktop builds.
- Any AI feature or paid third-party service.
- An admin screen for support tickets and deletion requests (admin RPCs exist; the UI does not).

### 4.3 Constraints and Assumptions

**Constraints**

- Windows development machines with Android Studio, the Flutter SDK and the Android toolchain; Android only.
- One shared Supabase project (`tvyfizasdwfexcgkixpd`) for all three members. Only the team lead applies migrations; schema changes are never made concurrently.
- Supabase Free plan: projects may pause after inactivity; the built-in mailer on Free projects created on or after 3 June 2026 uses locked link-only auth email templates, delivers only to team addresses, and is limited to 2 emails per hour; custom SMTP or a Send Email hook (free) raises this to 30 emails per hour and unlocks the templates.
- No custom backend server — all server logic is PostgreSQL plus PostgREST and RLS.
- No paid services, no maps keys, no analytics or crash-reporting SDKs.

**Assumptions**

- Both parties have network access during normal use and during the demo.
- Collectors are approved by an allowlisted admin before they can accept jobs.
- Reference prices are seeded and updated by the operator in SQL.
- Cash payment happens physically at pickup; the app records the customer's confirmation.
- The operator completes the Supabase Dashboard Redirect URL / Site URL / SMTP follow-up before outside users are onboarded.

---

## 5. Software Requirements Specification (SRS)

### 5.1 Stakeholders and Personas

| Persona | Description | Goals |
|---|---|---|
| **Ayesha Khan — Customer** | 34, schoolteacher, G-11 Islamabad. Sells household scrap every 2–3 months. Mid-range Android phone on mobile data. Low tolerance for unnecessary forms. | Know what scrap is worth today; get a reliable collector; know she was paid the right amount; keep proof |
| **Rashid Ali — Collector (Kabariwala)** | 41, independent collector with a Suzuki pickup, I-8. Wants ready jobs nearby with an idea of size before driving. | Find work without wasted trips; win a job fairly; record weights once; see earnings |
| **Sajid — Operator (not a profile role)** | Manages materials, reference prices and the `admin_users` allowlist through SQL; reviews kabariwala accounts in the Admin Review console | Change a price without shipping an app; approve or suspend collectors with an audit trail |
| **Course instructor / examiner** | Evaluates the project, demo and viva | See a genuine schema, server-side authorisation and money, concurrency safety, a coherent design system and teamwork |

**Jobs to be done**

| Actor | Job | Success signal |
|---|---|---|
| Customer | "Know what my scrap is worth today." | Sees a reference price and an estimate in under 60 seconds |
| Customer | "Get someone reliable to collect it." | Pickup accepted by an approved collector |
| Customer | "Know I was paid the right amount." | Server total and numbered receipt |
| Collector | "Find work near me without wasted trips." | Open jobs list with area, size and value |
| Collector | "Get the job before someone else." | Atomic accept with a clear loser message |
| Collector | "Record weights once, correctly." | Weigh form and server total |
| Operator | "Change a price without shipping an app." | Insert a new `material_prices` row |
| Operator | "Approve a kabariwala safely." | Admin decision recorded with reason and audit entry |

### 5.2 Functional Requirements

The base functional requirements (FR-01 to FR-30) and their owners are:

| ID | Requirement | Actor | Validation / error | Owner |
|---|---|---|---|---|
| FR-01 | Sign up with full name, phone, email, password and role | Visitor | Name 2–80 chars; phone `^(\+92\|0)3[0-9]{9}$`; password ≥ 8; role ∈ {customer, collector} | Sajid |
| FR-02 | Sign in with email + password | User | Invalid credentials → specific message | Sajid |
| FR-03 | Restore session on launch | System | If profile missing → recovery/startup gate | Sajid |
| FR-04 | Collectors start as `pending` and cannot accept jobs | System | `COLLECTOR_NOT_ACTIVE`; pending screen | Sajid |
| FR-05 | View and edit own name, phone, city, area | User | Same field rules; role/status immutable | Nouman |
| FR-06 | List active materials with current reference price | User | Read-only; sorted by `sort_order` (client sort options) | Nouman |
| FR-07 | Filter materials by text and category | User | Case-insensitive; no result → specific empty state | Nouman |
| FR-08 | Show price age ("updated 2 h ago") | User | Based on `price_updated_at` | Nouman |
| FR-09 | Estimate value from quantities | Customer | 1–8 materials; 0.1–500 kg each; labelled estimate | Nouman |
| FR-10 | Request a pickup with address, area, city, date, slot, notes, items | Customer | Date today..+14 days; slot ∈ {morning, afternoon, evening}; address 10–160; notes ≤ 300 | Nouman (UI) / Sajid (RPC) |
| FR-11 | Snapshot current price per item at booking time | System | No current price → `PRICE_MISSING`; nothing written | Sajid |
| FR-12 | Compute estimated total in Postgres | System | `sum(round(grams × price / 1000))` | Sajid |
| FR-13 | List own bookings (customer) | Customer | RLS; newest first | Nouman |
| FR-14 | List own jobs (collector) | Collector | RLS; accepted / in progress / weighed / completed | Hasnain |
| FR-15 | List open jobs without customer PII | Collector | Area, city, date, slot, kg, value, item count only | Hasnain (UI) / Sajid (RPC) |
| FR-16 | Accept a job atomically | Collector | `BOOKING_ALREADY_TAKEN`; `COLLECTOR_NOT_ACTIVE` | Hasnain (UI) / Sajid (RPC) |
| FR-17 | Start a job | Assigned collector | `accepted → in_progress`; else `INVALID_STATE` | Hasnain |
| FR-18 | Submit actual grams per material | Assigned collector | Exact material set; 0–500 kg per item | Hasnain (UI) / Sajid (RPC) |
| FR-19 | Compute final total from snapshots | System | Same rounding rule; return total | Sajid |
| FR-20 | Confirm and record cash payment | Customer | `weighed → completed`; idempotency guard | Sajid |
| FR-21 | Generate numbered receipt | System | `SKR-YYMMDD-####`, unique | Sajid |
| FR-22 | View receipt | Both participants | RLS; read-only | Nouman |
| FR-23 | View earnings and completed jobs | Collector | Sum of own transactions | Hasnain |
| FR-24 | Cancel a booking | Customer | Only `requested` / `accepted`; `INVALID_STATE` otherwise | Sajid |
| FR-25 | Realtime status updates | Both | Booking row change → refresh | Sajid |
| FR-26 | Sign out | User | Clears session, returns to login/welcome | Nouman |
| FR-27 | Show pending-approval screen | Pending collector | No shell access | Sajid |
| FR-28 | Block suspended accounts | Suspended user | Reason shown; sign out available | Sajid |
| FR-29 | Verify no cross-user data access | System | RLS + audit script | Sajid |
| FR-30 | Support light and dark themes | System | Both pass contrast checks | All (own screens) |

### 5.3 Functional Requirements Added in v1.1.0

These requirements were implemented after the initial `v1.0.0` loop, across Phases 0–6 and the free-plan auth update:

| ID | Requirement | Actor | Key rules / evidence | Owner (phase) |
|---|---|---|---|---|
| FR-31 | Email verification is link-first; a 6-digit code is optional | Visitor | Confirmation link handled via `smartkabari://auth-callback` with PKCE; code fields shown only when `AUTH_EMAIL_OTP=true` | Sajid |
| FR-32 | Password recovery by link, including cold start | User | Recovery link opens `/reset-password` even when the app was closed (`RecoveryAwarePkceStorage`); new password ≥ 8; stays signed in; "Cancel and sign out" exits recovery | Sajid |
| FR-33 | Resend and re-check from check-inbox screens | Visitor | "Resend email" with 60-second cooldown; "I've opened the link" re-check; clear status messages | Sajid |
| FR-34 | Pending approval updates automatically | Pending collector | Verified banner, review status, last checked time; refresh on pull, app resume, button and Realtime `profiles` stream | Sajid |
| FR-35 | Suspended state explains why | Suspended user | Shows status reason from `profiles.status_reason`; sign out | Sajid |
| FR-36 | Admin review console | Allowlisted admin | Server-checked `is_admin()`; tabs Pending / Active / Suspended / Audit log; actions approve / reject / suspend / reactivate with 3–300 character reason; self-action blocked; row locks; one audit row per decision | Sajid |
| FR-37 | In-app notification feed and bell | Both roles | Generated only by DB triggers; 12 kinds; grouped Today / Yesterday / Earlier; unread count; mark one / mark all read; tap opens related pickup, receipt or active jobs | Sajid |
| FR-38 | Saved addresses | Customer | Max 10; label 1–40 chars unique per customer; address 10–160; area 2–64 characters from the picker or typed "Other"; edit, delete with confirmation; reuse while requesting a pickup | Sajid |
| FR-39 | Support requests | Both roles | Category ∈ {account, pickup, payment, bug, other}; subject 3–120; message 10–1000; history with status open / in review / resolved; admin RPCs for review | Sajid |
| FR-40 | Account deletion request and cancel | Both roles | Reason 10–1000 chars; sets `deletion_requested_at`; pending state shown on Profile, Support and collector profile; cancel keeps the account; not immediate deletion | Sajid |
| FR-41 | First-run onboarding | Visitor / new user | Welcome screen with role choices and links to Help, Privacy, Terms; customer and collector walkthroughs shown once per role and stored locally | Sajid |
| FR-42 | Device-local settings | User | Theme system / light / dark; alert switches (pickup updates, pickup reminders, price alerts) stored locally; copy states push is not enabled | Sajid |
| FR-43 | Help & FAQ and legal pages | Visitor / user | Role-aware FAQ (customer vs kabariwala); Privacy Policy and Terms of Use readable signed out or in | Sajid |
| FR-44 | Offline awareness | System | Live-region offline banner; reconnect signal refreshes root providers; writes show mapped retryable errors and are never queued | Sajid |
| FR-45 | Customer enhancements | Customer | Pickups slip search; receipt copy/share as text and copy receipt number; "Book again"; material detail accept/not-accept guidance and "Estimate with this"; saved-address selector in request form | Nouman (screens) + Sajid (phase work) |
| FR-46 | Collector enhancements | Collector | Jobs area filter, sort (soonest, heaviest, highest value, area), NEW badge; job-detail next-step note; active jobs next-action chips; weigh prefill, estimated-weight warning, step semantics, contact call/WhatsApp after accept; earnings summary cards, period filters, slip search, day grouping, receipt links; collector profile summary | Hasnain (screens) + Sajid (phase work) |
| FR-47 | Profile enhancements | Both roles | Appearance and alert preferences, Activity & notifications tile with unread count, Saved addresses (customers), Help & FAQ, Support, Privacy, Terms, collector stats (completed jobs, total earnings, approval status), deletion-pending badge | Nouman (screen) + Sajid (phase work) |

### 5.4 Non-Functional Requirements

| Category | Requirement | Target / verification |
|---|---|---|
| Performance | Cold start to first frame on a mid-range device | ≤ 2.5 s |
| Performance | Catalogue list scroll | 60 fps with 8–100 rows (78 seeded); `ListView.builder` |
| Performance | Any RPC round trip on the demo network | ≤ 1.5 s p95; loading state after 300 ms |
| Reliability | No partial writes | Every multi-row mutation is one function call = one transaction |
| Reliability | Duplicate submit | Buttons disabled while pending; DB guards idempotency (`transactions.booking_id` unique, state guards) |
| Security | Server-side authorisation | RLS on all tables; no write grants; `SECURITY DEFINER` functions check caller, role and state |
| Security | Admin isolation | No admin value in `user_role`; `admin_users` allowlist has no client write grant; admin RPCs re-check `is_admin()` |
| Security | Secret handling | Publishable key only in git-ignored `config/dev.json`; signing keys git-ignored; `git log -p` audit before release |
| Privacy | Data minimisation | Name, phone, city and area plus one optional profile picture; no location, documents or proof photos |
| Privacy | Counterpart visibility | Phone and address only for accepted or later paired bookings; open jobs return no PII |
| Usability | Core loop completion by a first-time user | ≤ 90 s with seeded data |
| Usability | Errors | Cause + recovery, near the field or action; mapped messages only, never raw exceptions |
| Accessibility | Contrast | Text ≥ 4.5:1; large text ≥ 3:1; palette and contrast pairs asserted in `test/core/theme_test.dart` |
| Accessibility | Touch targets | ≥ 48×48 dp |
| Accessibility | Screen reader | Every icon-only control has a label; status is read as text |
| Accessibility | Text scaling | Usable at 200% without clipping primary actions; widget tests cover the main screens |
| Maintainability | Layers | No feature imports another feature's internals; no SQL strings in UI; no feature touches `Supabase.instance` |
| Maintainability | Static analysis | `flutter analyze` zero issues; `dart format --set-exit-if-changed` clean |
| Testability | Automated tests | 332 unit/widget tests across 43 test files, all passing (288 across 36 files at `v1.1.0`) |
| Compatibility | Android | minSdk 24, targetSdk 36, compileSdk 36; portrait primary, landscape usable |
| Localisation | Language | English only; PKR formatting; Islamabad areas |
| Offline | Behaviour | Read-only loaded screens stay visible; writes fail with retry; no offline queue |
| Cost | Infrastructure | Supabase Free; zero paid services |

### 5.5 Business Rules and Validation

| Rule | Value / constraint | Enforced in |
|---|---|---|
| Full name | 2–80 characters | Dart validators and `profiles` check |
| Phone | Pakistani mobile: `^(\+92\|0)3[0-9]{9}$` (UI hint `03XX XXXXXXX` or `+92 3XX XXXXXXX`) | Dart validator, `handle_new_user`, `update_my_profile` |
| Email | Standard email shape; unique in Supabase Auth | Dart validator, Supabase Auth |
| Password | At least 8 characters | Dart validator, Supabase Auth minimum |
| Pickup address | 10–160 characters after trimming | Request form and `create_booking` |
| Area | Chosen from a searchable picker of 271 Islamabad areas in six groups (sectors F & E, G & H, I/D/C, commercial & civic, housing societies, rural & suburban), or typed as "Other"; 2–64 characters after trimming | Area picker sheet, `Validators.area`, `create_booking`, `update_my_profile` and `save_saved_address` (0016), plus table checks |
| City | Default and read-only `Islamabad` | Request form and DB default |
| Pickup date | Today to today + 14 days (calendar date, never converted to UTC) | Slot picker and `create_booking` (`INVALID_DATE`) |
| Pickup slot | `morning` (9 am–12 pm), `afternoon` (12–3 pm), `evening` (3–6 pm) | Slot picker and `create_booking` (`INVALID_SLOT`) |
| Notes | Optional, at most 300 characters | Request form and DB check |
| Booking items | 1–8 items, unique material ids, each estimated 100–500,000 grams (0.1–500 kg) | Estimate/request UI and `create_booking` |
| Actual weights | Exactly the booking's material set; each 0–500,000 grams; 0 means not handed over | Weigh screen and `submit_weights` |
| Final total | Never sent by the client; computed by the server from snapshot prices | `submit_weights`, `confirm_booking` |
| Cancellation | Only while `requested` or `accepted` | `cancel_booking` |
| Saved-address label | 1–40 characters, unique per customer; at most 10 saved addresses | Saved address form and `save_saved_address` |
| Support request | Category enumerated; subject 3–120; message 10–1000 | Support form and `create_support_request` |
| Account deletion reason | 10–1000 characters; one pending request at a time | Deletion dialog and `request_account_deletion` |
| Admin decision reason | 3–300 characters after trimming; admin cannot act on self | `admin_review_collector` and audit log checks |
| Admin note (support) | At most 1000 characters | `admin_update_support_request` |

### 5.6 Error Taxonomy

Every user-visible failure maps to a specific, calm message. Raw exception text is never displayed; unknown errors show "Something went wrong. Please retry." in release.

**Core business and network errors**

| Code | Raised by | User message | UI action |
|---|---|---|---|
| `BOOKING_ALREADY_TAKEN` | `accept_booking` | "Another kabariwala accepted this pickup first." | Refresh list / back to jobs |
| `INVALID_STATE` | transitions | "This pickup has already moved on. Refresh to see the latest status." | Refresh |
| `NOT_PARTICIPANT` | RPCs | "You don't have access to this pickup." | Back |
| `COLLECTOR_NOT_ACTIVE` | accept / start / weigh | "Your collector account is still pending approval." | Pending screen / refresh |
| `PRICE_MISSING` | `create_booking` | "A reference price is missing for one material. Try again later." | Stay, edit, refresh rates |
| `INVALID_QUANTITY` | create / weigh | "Check the weights. Each material needs a valid amount." | Focus first invalid field |
| `INVALID_SLOT` / `INVALID_DATE` | `create_booking` | "Choose a pickup date within the next 14 days." | Focus date |
| `PHONE_INVALID` | trigger / profile update | "Enter a valid Pakistani mobile number (03XX XXXXXXX)." | Focus phone |
| `23505` unique violation | Postgres | "That material is already in this pickup." | Remove duplicate |
| `PGRST301` / JWT | PostgREST | "Your session expired. Please sign in again." | Sign out |
| Network / timeout | Client | "Can't reach SmartKabari. Check your internet and retry." | Retry button |
| `invalid_credentials` | Supabase Auth | "Email or password is incorrect." | Stay on form |
| `user_already_exists` | Supabase Auth | "An account with this email already exists." | Go to login |

**Added in v1.1.0**

| Code | Raised by | User message / behaviour |
|---|---|---|
| `FORBIDDEN` | admin RPCs, role checks | "You don't have permission to do that." |
| `INVALID_ACTION` | `admin_review_collector` | "That review action isn't allowed." |
| `INVALID_REASON` / `REASON_REQUIRED` | `admin_review_collector` | "Enter a reason between 3 and 300 characters." |
| `NOT_FOUND` | admin and platform RPCs | "That account is no longer available. Refresh and try again." |
| `VERIFY_FAILED` | Auth verification | "We couldn't verify that code. Request a new one and try again." |
| `DUPLICATE_LABEL` | `save_saved_address` | "You already have a saved address with that label." |
| `ADDRESS_LIMIT` | `save_saved_address` | "You can save up to 10 addresses." |
| `TOO_MANY_REQUESTS` | rate-limited RPCs (e.g. support) | "You already have several open requests. Wait for a reply or resolve them first." |
| `ALREADY_REQUESTED` | `request_account_deletion` | "An account deletion request is already pending." |
| `INVALID_CATEGORY` | `create_support_request` | "Choose a support category." |
| `weak_password` | Supabase Auth | "Choose a stronger password (at least 8 characters)." |
| `user_not_found` | Supabase Auth recovery | "We couldn't find an account with that email." |
| `over_email_send_rate_limit` / `over_request_rate_limit` / `rate_limit_exceeded` | Supabase Auth | "Too many attempts. Wait a minute, then try again." (retryable) |
| `same_password` | Supabase Auth | "Choose a password different from your current one." |
| `email_not_confirmed` | Supabase Auth sign-in | Link-first mode: "Your email isn't verified yet. Open the link in your inbox or resend the email." OTP mode: "…Enter the code from your inbox or resend the email." The login screen also routes to `/verify-email`. |
| `otp_expired` / `invalid_otp` | Supabase Auth | Link-first mode: "That link has expired or was already used. Request a new email and try again." OTP mode: "That code is incorrect or has expired. Check the digits or request a new code." |

Each `AppFailure` carries `code`, `message` and `isRetryable`. `ErrorState` only shows a Retry button when `isRetryable` is true.

### 5.7 Use Cases

**UC-01 — Customer requests and completes a pickup**

| Field | Description |
|---|---|
| Actor | Customer (active) |
| Precondition | Signed in, email verified, profile `active` |
| Main flow | 1. Browse catalogue or open Estimate. 2. Add materials and weights. 3. Continue to Request pickup; optionally pick a saved address. 4. Choose date and slot, submit. 5. Server creates booking with snapshot prices. 6. Wait for collector; cancel if needed while requested/accepted. 7. When `weighed`, review breakdown and confirm cash payment. 8. Open receipt and copy/share it. |
| Alternate flows | A1 No current price → `PRICE_MISSING`, nothing written. A2 Invalid date/slot/quantity → focused inline guidance. A3 Double tap → button disabled, single booking. A4 Collector never accepts → customer cancels. |
| Postcondition | Booking `completed`, exactly one transaction with unique receipt number |

**UC-02 — Collector accepts, starts and weighs a job**

| Field | Description |
|---|---|
| Actor | Collector (active) |
| Precondition | Approved collector (`account_status = active`) |
| Main flow | 1. Open Jobs, filter by area, optionally sort. 2. Open a job detail (area, size, estimate only). 3. Accept, confirming the dialog. 4. Job moves to Active with customer contact and address. 5. Start trip. 6. Enter actual kg per material and record weights. 7. Server returns final total. 8. Wait for customer confirmation; amount appears in Earnings. |
| Alternate flows | A1 Race lost → `BOOKING_ALREADY_TAKEN`, back to jobs. A2 Pending account → `COLLECTOR_NOT_ACTIVE`. A3 Missing/extra material or out-of-range weight → `INVALID_QUANTITY`, nothing written. A4 State already moved → `INVALID_STATE`, refresh. |
| Postcondition | Booking `weighed` (or `completed` after customer confirms), transaction visible in earnings |

**UC-03 — Admin reviews a kabariwala account**

| Field | Description |
|---|---|
| Actor | Admin (in `admin_users` allowlist) |
| Precondition | Signed in; `is_admin()` returns true; console entry visible in Profile |
| Main flow | 1. Open Profile → Admin review (or `/admin`). 2. See collector queue for Pending, Active or Suspended. 3. Choose an action (approve, reject, suspend, reactivate). 4. Enter a 3–300 character reason. 5. Server locks the target row, validates transition and self-action, updates `profiles`, writes one `admin_audit_log` row, and triggers a notification. 6. Audit log tab shows the decision. |
| Alternate flows | A1 Non-admin opens `/admin` → redirected home; RPC returns `FORBIDDEN`. A2 Admin targets self → blocked. A3 Invalid state or reason → specific error, no change. |
| Postcondition | Collector's `account_status` changed, audit entry appended, pending collector notified (for approve) or their screen updates via Realtime |

**UC-04 — Customer or collector requests account deletion and later cancels**

| Field | Description |
|---|---|
| Actor | Signed-in user |
| Precondition | Profile loaded with no pending deletion |
| Main flow | 1. Open Support. 2. Choose "Request account deletion". 3. Give a reason of 10–1000 characters. 4. Server sets `deletion_requested_at`. 5. Profile shows a "DELETION PENDING" badge; Support explains the request and offers "Cancel deletion request". 6. Cancel clears the request. |
| Alternate flow | Second request while pending → `ALREADY_REQUESTED`. |
| Postcondition | `deletion_requested_at` set or cleared; account is not deleted immediately |

**UC-05 — Password recovery on a cold start**

| Field | Description |
|---|---|
| Actor | User who forgot a password |
| Precondition | App may be closed completely |
| Main flow | 1. Tap "Forgot password?" on Login. 2. Enter email, send reset link. 3. Open the link in the email on the same phone. 4. Android dispatches `smartkabari://auth-callback` to the app; PKCE exchange occurs during initialization; `RecoveryAwarePkceStorage` records the recovery intent. 5. App opens `/reset-password` on the first frame. 6. Enter and confirm a new password (≥ 8). 7. Password updated; user stays signed in. |
| Alternate flow | Code mode (`AUTH_EMAIL_OTP=true`): enter the 6-digit reset code instead of opening the link. |
| Postcondition | Password changed; recovery flag cleared; normal routing resumes |

---

---

## 6. System Architecture

### 6.1 Architectural Overview

SmartKabari uses a **serverless-style, database-as-backend architecture**. The Flutter Android app talks directly to a single Supabase project over HTTPS using the official `supabase_flutter` SDK. There is no custom API server to deploy or secure. The database is the backend.

```mermaid
flowchart LR
  C["Customer app<br/>Flutter"] -->|"HTTPS / JWT"| S["Supabase"]
  K["Collector app<br/>Flutter"] -->|"HTTPS / JWT"| S
  A["Admin (allowlisted)<br/>hidden console in app"] -->|"HTTPS / JWT"| S
  O["Operator<br/>SQL editor"] -->|"SQL"| P[("PostgreSQL")]
  S --- AU["Auth"]
  S --- P
  S --- R["Realtime"]
  S --- API["PostgREST"]
```

- **Supabase Auth** issues and refreshes sessions (email/password, PKCE).
- **PostgREST** serves `SELECT` queries and `rpc` calls with the caller's JWT; Row Level Security decides which rows are visible.
- **PostgreSQL** holds all tables, views, enums, triggers and `SECURITY DEFINER` functions. It is the only place where money, state transitions and authorisation decisions are made.
- **Supabase Realtime** streams changes on `bookings`, `profiles` and `notifications` to subscribed screens, respecting RLS.

```mermaid
flowchart TB
  subgraph App["Flutter app (single Android module)"]
    UI["Presentation<br/>screens · feature widgets"]
    APP["Application<br/>Riverpod controllers / notifiers"]
    DOM["Domain<br/>enums · models · inputs · repository interfaces"]
    DATA["Data<br/>Supabase repositories · local stores"]
    CORE["Core<br/>theme · router · formatting · validation · pricing · shared widgets · DI · connectivity"]
    UI --> APP --> DOM
    APP --> DATA
    DATA --> DOM
    UI --> CORE
    APP --> CORE
    DATA --> CORE
  end
  DATA -->|"PostgREST select / rpc"| PG[("Supabase PostgreSQL<br/>RLS · RPC · triggers")]
  DATA -->|"Auth SDK (PKCE, deep links)"| AU["Supabase Auth"]
  DATA -->|"Realtime channels"| RT["Supabase Realtime"]
```

### 6.2 Technology Stack

| Layer | Technology | Version in project | Why it was chosen |
|---|---|---|---|
| UI framework | Flutter (Dart 3) | Flutter 3.50.2, Dart 3.14.2; SDK constraint `^3.5.0` | Course requirement; single codebase; strong widget testing; custom painting for paper grain and perforations |
| Backend SDK | `supabase_flutter` | `^2.18.3` | Official client; supports `publishableKey`; stable callback Realtime API; PKCE auth |
| State management | `flutter_riverpod` | `^2.5.1` | Explicit async states, testable provider overrides, no code generation |
| Navigation | `go_router` | `^14.2.7` | Declarative routes, redirect guards, `StatefulShellRoute.indexedStack`, deep-link ready |
| Formatting | `intl` | `^0.19.0` | Date and number formatting |
| Local storage | `shared_preferences` | `^2.5.6` | Device-local settings, onboarding flags and estimate draft |
| External intents | `url_launcher` | `^6.3.3` | Call and WhatsApp actions on an accepted job |
| Database | Supabase PostgreSQL | Hosted (project `tvyfizasdwfexcgkixpd`) | Constraints, enums, RLS, `SECURITY DEFINER` functions, triggers, Realtime |
| Auth | Supabase Auth | Hosted | Email/password, email confirmation, recovery, PKCE |
| Linting | `flutter_lints` | `^4.0.0` | Static analysis |
| Fonts | Fraunces, Inter Tight, IBM Plex Mono | Bundled in `assets/fonts/` (SIL OFL) | Distinctive Kraft Ledger typography with no runtime font fetching |
| Icons | Material Icons | Built in (`uses-material-design: true`) | Default icon family after `phosphor_flutter` stopped compiling on Flutter 3.50 (documented deviation) |

**Explicitly rejected choices**

| Rejected | Reason |
|---|---|
| Firebase | Stack moved to Flutter + Supabase for the course; avoids Firebase/Gradle baggage and keeps SQL and RLS as first-class learning outcomes |
| Custom backend server | Adds deployment, auth and CORS work without improving the course outcomes; Postgres functions and RLS are the backend |
| Client-side totals | Would let a tampered client set the amount it is paid; totals must be computed where the client cannot reach |
| Code generation (`freezed`, `build_runner`, `riverpod_generator`) | Three contributors working in parallel would fight over generated files; hand-written immutable models are small and explicit |
| Admin value in `profiles.role` | Privilege-escalation risk if a client could ever write it; replaced by a SQL-seeded `admin_users` allowlist and RPC-only admin actions |
| `Navigator.push` in features | Bypasses route guards and deep links; all navigation uses `context.go` / `context.push` with `AppRoutes` |
| Google Maps / live location | Privacy and paid API keys; out of scope |
| `phosphor_flutter` 2.1.0 | Pinned version no longer compiles on Flutter 3.50 because `IconData` is final; Material vector icons with matching semantics are used instead |
| Any AI API, online payment or SMS/email provider | Cost, dependency and scope |

### 6.3 Layered Architecture

Dependency direction is strictly one-way:

```text
presentation  →  application  →  domain  ←  data
                      ↓
                     core
```

| Layer | Location | May import | Must not |
|---|---|---|---|
| Presentation | `lib/features/*/presentation/` | own application, `core`, `domain` | another feature's presentation/application, `data`, `supabase_flutter` |
| Application | `lib/features/*/application/` | repository interfaces via providers, `domain`, `core` | `supabase_flutter`, Flutter widgets |
| Domain | `lib/domain/` | Dart only | Flutter, Supabase, other layers |
| Data | `lib/data/supabase/`, `lib/data/local/` | `domain`, `core`, `supabase_flutter`, `shared_preferences` | presentation |
| Core | `lib/core/` | Flutter, Dart, theme, widgets | `features`, `data` |

**Hard rules enforced throughout the codebase**

1. No feature calls `Supabase.instance` directly. Only `lib/data/supabase/*` and the composition root do.
2. No SQL statements in Dart. Only RPC names and PostgREST `select` projection strings appear, inside `lib/data/supabase/*`.
3. No booking total is computed in the UI. Screens read `estimatedTotalPaisa`, `finalTotalPaisa` and `lineTotalPaisa` returned by the server. The only duplicate of the rounding rule is the local estimate calculator (`Pricing`), which never writes a total to the database.
4. Shared widgets come from `lib/core/widgets/widgets.dart`; feature-specific widgets stay inside their feature.
5. Features navigate only through `AppRoutes` and `context.go` / `context.push`.
6. Feature controllers are `.autoDispose` where screen-scoped, and action controllers invalidate the relevant list providers after a successful mutation.

### 6.4 Repository Structure

```text
SmartKabari/
├── android/                         # Android project, manifest, launcher icons, signing config
├── assets/
│   ├── brand/                       # logo emblem, full logo and 1024px exports
│   ├── fonts/                       # Fraunces, InterTight, IBMPlexMono
│   └── licenses/                    # font/licence assets
├── config/
│   ├── dev.example.json             # committed placeholders
│   └── dev.json                     # git-ignored real URL + publishable key
├── docs/
│   ├── 00_MASTER_SPEC.md            # master product & engineering specification
│   ├── 01_PART_A_SAJIDULLAH.md      # Part A work package
│   ├── 02_PART_B_NOUMAN.md          # Part B work package
│   ├── 03_PART_C_HASNAIN.md         # Part C work package
│   ├── PROJECT_REPORT.md            # this report
│   ├── UI_REDESIGN_PLAN.md          # Kraft Ledger 2.0 redesign plan
│   └── screenshots/                 # 58 evidence PNGs (v1.0.0 device pass)
├── lib/
│   ├── main.dart                    # composition root, Supabase init, preloads
│   ├── app.dart                     # MaterialApp.router, startup gate, recovery listener
│   ├── core/
│   │   ├── auth/recovery_pkce_storage.dart
│   │   ├── config/{areas,auth_config,env,slots}.dart
│   │   ├── connectivity/connectivity_bus.dart
│   │   ├── di/providers.dart
│   │   ├── error/app_failure.dart
│   │   ├── formatting/{dates,money,status_steps,weight}.dart
│   │   ├── platform/contact_launcher.dart
│   │   ├── pricing/estimate.dart
│   │   ├── router/{app_router,routes}.dart
│   │   ├── theme/{app_colors,app_theme,app_tokens,app_typography}.dart
│   │   ├── validators/validators.dart
│   │   └── widgets/{widgets,offline_banner}.dart
│   ├── domain/
│   │   ├── enums.dart
│   │   ├── inputs/{booking_item_input,create_booking_input}.dart
│   │   ├── models/                  # 16 model/enum files
│   │   └── repositories/            # 10 repository interfaces
│   ├── data/
│   │   ├── local/{estimate_draft_store,shared_preferences_settings_repository}.dart
│   │   └── supabase/                # 9 repositories, mappers, error mapper
│   └── features/
│       ├── addresses/               # saved addresses
│       ├── admin/                   # hidden Admin Review console + entry button
│       ├── auth/                    # login, signup, verify, recovery, pending, suspended, startup gate
│       ├── booking/                 # customer booking detail, cancel, confirm
│       ├── catalog/                 # catalogue, material detail, shared category metadata
│       ├── collector/               # jobs, job detail, active jobs, weigh, earnings
│       ├── estimate/                # estimate calculator
│       ├── gallery/                 # debug-only design gallery
│       ├── home/                    # customer home
│       ├── notifications/           # activity feed + bell
│       ├── onboarding/              # welcome + walkthrough
│       ├── pickups/                 # pickups history + receipt
│       ├── profile/                 # shared profile screen, avatar controller + settings
│       ├── request/                 # pickup request form
│       ├── settings/                # local settings controller
│       ├── shared/                  # placeholder screen
│       ├── shell/                   # customer/collector tab shells
│       └── support/                 # support, help/FAQ, legal
├── supabase/
│   ├── migrations/                  # 0001 … 0016 SQL migrations
│   ├── seed.sql                     # 78 materials across 10 categories + current prices
│   └── tests/security_audit.sql     # 10-check audit script (incl. avatar bucket)
├── test/
│   ├── brand_assets_test.dart       # brand asset presence/shape checks
│   ├── core/                        # 10 test files
│   ├── fakes/fake_repositories.dart # hand-written test doubles
│   └── features/…                   # 32 test files across 15 feature folders
├── tools/generate_brand_assets.py   # regenerates logo-derived brand and Android icon assets
├── .github/workflows/ci.yml         # format + analyze + test on PR and main
├── android/key.properties.example   # template for release signing (real file git-ignored)
├── analysis_options.yaml
├── pubspec.yaml / pubspec.lock
└── README.md
```

On `main` the `lib/` tree contains **128 Dart files (≈ 21,388 lines)** and the `test/` tree contains **43 test files plus fakes (≈ 10,730 lines)**. At the `v1.1.0` tag the equivalents were 126 files (≈ 16,400 lines) and 36 test files (≈ 8,400 lines).

### 6.5 State Management

SmartKabari uses **Riverpod 2 without code generation**. Providers are declared explicitly in `lib/core/di/providers.dart` and in each feature's `application/` folder.

**Root providers (composition and session)**

| Provider | Type | Purpose |
|---|---|---|
| `supabaseClientProvider` | `Provider<SupabaseClient>` | The single Supabase client; only repositories and auth touch it |
| `authRepositoryProvider` | `Provider<AuthRepository>` | Wraps Supabase Auth behind a minimal interface |
| `adminRepositoryProvider` | `Provider<AdminRepository>` | Admin check, collector queue, review, audit |
| `catalogRepositoryProvider` | `Provider<CatalogRepository>` | Catalogue reads |
| `customerBookingRepositoryProvider` | `Provider<CustomerBookingRepository>` | Create, list, fetch, watch, cancel, confirm, receipt |
| `collectorRepositoryProvider` | `Provider<CollectorRepository>` | Open jobs, own jobs, accept, start, weigh, earnings |
| `profileRepositoryProvider` | `Provider<ProfileRepository>` | Fetch/update own profile, watch profile, sign out |
| `notificationRepositoryProvider` | `Provider<NotificationRepository>` | List, watch, mark read |
| `savedAddressRepositoryProvider` | `Provider<SavedAddressRepository>` | Saved address CRUD |
| `supportRepositoryProvider` | `Provider<SupportRepository>` | Support requests, account deletion |
| `settingsRepositoryProvider` | `Provider<SettingsRepository>` | Device-local settings |
| `estimateDraftStoreProvider` | `Provider<EstimateDraftStore>` | Device-local estimate draft |
| `initialSettingsProvider`, `initialEstimateDraftProvider` | `Provider` overrides | Values preloaded before `runApp` |
| `authControllerProvider` | `AsyncNotifierProvider<AuthController, Profile?>` | Session + profile state, all auth actions |
| `currentProfileProvider` | derived provider | Current profile for screens |
| `emailOtpEnabledProvider` | `Provider<bool>` | Reflects `AuthConfig.emailOtpEnabled` |
| `passwordRecoveryActiveProvider` | `StateProvider<bool>` | Forces recovery routing until reset or cancel |
| `passwordRecoveryEventsProvider` | `StreamProvider<void>` | Fires when Supabase exchanges a recovery link |
| `authSessionProvider` | `StreamProvider<String?>` | Signed-in user id, emitted immediately then on auth changes |
| `adminStatusProvider` | `FutureProvider<bool>` | Server-checked `is_admin()`; fails closed to `false`; rebuilds per user |
| `myProfileStreamProvider` | `StreamProvider<Profile?>` | Owner-scoped Realtime stream of own profile (pending auto-detect) |
| `settingsControllerProvider` | `NotifierProvider<SettingsController, AppSettings>` | Theme + onboarding + alert preferences |
| `reconnectSignalProvider` | `ChangeNotifierProvider<ReconnectSignal>` | Emits when connectivity returns, so root data providers refetch |
| `appRouterProvider` | `Provider<GoRouter>` | The single router; refreshes on session, profile, admin and settings changes |

**Feature controllers**

Each feature owns an `application/` controller that depends only on repository interfaces. Examples: `CatalogController`, `EstimateController`, `RequestFormController`, `PickupsController`, `BookingDetailProviders` / `BookingActionController`, `SavedAddressesController`, `ProfileEditController`, `OpenJobsController`, `JobDetailController`, `ActiveJobsController`, `WeighController`, `EarningsController`, `NotificationsController`, `SupportController`, `SettingsController`, `AuthController`.

Why this works well for a three-person team:

- A controller can be tested by overriding one provider with a fake repository — no server, no widget tree required for pure state tests.
- Screens watch immutable state and call controller methods, so UI changes are understandable in isolation.
- `.autoDispose` feature controllers release state when leaving a screen; list providers are invalidated after actions (accept, start, weigh, confirm, cancel, mark read, save address) so ledgers update immediately.
- No generated files means merging work from three branches never conflicts on codegen output.

### 6.6 Routing and Navigation Guards

Navigation is owned by a single `GoRouter` (`lib/core/router/app_router.dart`). It uses:

- **Root-level routes** for onboarding, auth, recovery, account states, admin, activity, support, help, legal pages, saved addresses, focused flows and detail screens.
- **Two `StatefulShellRoute.indexedStack` shells** for the customer tabs and collector tabs, each rendered with a custom `LedgerTabBar`.
- **`refreshListenable`** rebuilt whenever `authSessionProvider`, `authControllerProvider`, `adminStatusProvider` or `settingsControllerProvider` change.
- **A pure, unit-testable redirect function** `routeRedirect(...)` in `lib/core/router/routes.dart`.
- **An error builder** that shows a themed "That page does not exist." state with a non-retryable error and returns home.

**Redirect decision order** (`routeRedirect`)

1. If the auth/profile load is still in progress, stay (the startup gate is what the app shows during the initial load).
2. If a password recovery session is active, allow only `/reset-password`; every other path redirects there.
3. If there is no profile (signed out):
   - allow `/welcome` and `/walkthrough`;
   - if the welcome screen has not been seen yet (`settings.welcomeSeen` false), redirect to `/welcome`;
   - allow `/login`, `/signup`, `/verify-email`, `/forgot-password`, `/help`, `/privacy`, `/terms`;
   - otherwise redirect to `/login`.
4. If the profile is `pending` → allow only `/pending`.
5. If the profile is `suspended` → allow only `/suspended`.
6. If the user is signed in and tries to open `/welcome`, `/pending`, `/suspended`, a signed-out auth page (`/login`, `/signup`, `/verify-email`, `/forgot-password`) or a signed-in redirect page (`/forgot-password`, `/reset-password`) → redirect to `profile.homeRoute` (`/pending`, `/suspended`, `/customer/home` or `/collector/jobs`). `/help`, `/privacy` and `/terms` stay reachable while signed in.
7. First-run role walkthrough: if the walkthrough has not been completed for this role, redirect to `/walkthrough?role=customer` or `?role=collector`; once seen, `/walkthrough` redirects to the role home.
8. `/admin`: allowed only when the server-checked `adminStatusProvider` is true and finished loading; non-admins are redirected to their home. The admin RPCs re-check `is_admin()` regardless.
9. Role prefixes: a customer opening `/collector…` is sent to `/customer/home`; a collector opening `/customer…` is sent to `/collector/jobs`.

**Route naming:** all paths are constants or builders on `AppRoutes` (`AppRoutes.pickupDetail(id)`, `AppRoutes.receipt(id)`, `AppRoutes.collectorJobDetail(id)`, `AppRoutes.collectorWeigh(id)`, `AppRoutes.materialDetail(id)`, `AppRoutes.walkthroughFor(role)`). Features never hard-code path strings. The complete route list is in [Appendix A](#appendix-a---route-reference).

### 6.7 Data Access Rules

| Operation | Allowed mechanism | Location |
|---|---|---|
| Catalogue / material reads | PostgREST `select` on `material_current_prices` | `SupabaseCatalogRepository` |
| Customer bookings with items, counterpart and materials | PostgREST `select` with embedded relations on `bookings` | `SupabaseCustomerBookingRepository` |
| Collector own jobs, earnings source | PostgREST `select` on `bookings` / `transactions` with `collector_id = uid` | `SupabaseCollectorRepository` |
| Receipt | PostgREST `select` on `transactions` by `booking_id` | `SupabaseCustomerBookingRepository` |
| Profile | PostgREST `select` on `profiles` by `id`; profile-picture upload/delete in the private `avatars` bucket and signed-URL creation | `SupabaseProfileRepository` |
| Notifications, saved addresses, support tickets | PostgREST `select` filtered by RLS | respective Supabase repositories |
| Admin queue, audit, admin flag | `rpc` only (`is_admin`, `admin_list_collectors`, `admin_list_audit`) | `SupabaseAdminRepository` |
| Every mutation (booking create/accept/start/weigh/confirm/cancel, profile update, saved address save/delete, notification read, support create, deletion request/cancel, admin review, admin support update, avatar set/clear) | `rpc` only (avatar bytes upload to the `avatars` bucket under Storage RLS; `avatar_path` is set only by RPC) | respective Supabase repositories |
| Realtime | `.stream(primaryKey: ['id']).eq(...)` on `bookings`, or owner-filtered stream on `profiles` / `notifications` | repositories |

There are no `.insert()`, `.update()` or `.delete()` calls against business tables anywhere in the app. The client sends only user intent; the server derives ids, roles, statuses, timestamps, prices and totals.

**Failure mapping.** Every Supabase repository catches `PostgrestException`, `AuthException`, `SocketException` and timeouts and throws a typed `AppFailure` (`code`, `message`, `isRetryable`) using `mapError` / `mapAuthError` in `lib/data/supabase/error_mapper.dart`. Mapping also reports the code to the `ConnectivityBus`, which is how connectivity failures surface in the offline banner. UI widgets never display `error.toString()`.

### 6.8 Security Architecture

Three trust boundaries define the security model:

1. **Device (untrusted).** Anything the app sends can be forged, replayed or omitted. The client is treated as hostile.
2. **PostgREST + RLS (read boundary).** Clients hold only `SELECT` grants; policies decide which rows are visible and the embedded projections cannot leak other users' rows.
3. **PostgreSQL functions (write boundary).** Every write function is `SECURITY DEFINER` with `set search_path = ''`, fully qualified object names, a fresh `auth.uid()` lookup, and explicit checks of role, account status, ownership and state. Business failures are raised as `P0001` exceptions with stable codes.

| Threat | Control |
|---|---|
| Editing the total or price in the request | Client values ignored; totals and snapshots computed server-side |
| Reading another customer's booking | RLS: `customer_id = uid OR collector_id = uid`; items/transactions gated by parent visibility |
| Browsing customer identities before accepting | `list_open_jobs` / `get_open_job` return a reduced projection with no name, phone, address, notes, customer id |
| Self-granting admin | No admin value in `user_role`; `admin_users` is seeded by SQL with no client write grant; `is_admin()` is `SECURITY DEFINER`; admin RPCs re-check it, block self-actions and write an audit row |
| Replaying an accept | Single conditional `UPDATE` with state and `collector_id is null` guards |
| Calling an RPC with forged ids | Each function re-verifies caller participation and current state |
| Writing tables directly | No `INSERT`/`UPDATE`/`DELETE` grants for `anon` or `authenticated` |
| Reading without logging in | No `anon` grants on tables, views or functions |
| Forging notifications | Notifications are written only by triggers on booking/profile changes; clients can only read their own rows and flip `read_at` via RPCs |
| Uploading over another user's picture | Private `avatars` bucket; Storage RLS requires the object path to start with the caller's `<uid>/` folder; `set_my_avatar` re-checks the prefix, and display uses short-lived signed URLs |
| Leaking secrets | Only the publishable key is shipped; real config is git-ignored; keystore and `key.properties` are git-ignored; pre-release grep and audit |
| Cross-user data on shared device | Auth state is scoped per user; `adminStatusProvider` and profile streams rebuild on sign-out; session storage clears on sign-out |

### 6.9 Free-Plan Link-First Authentication Architecture

The live project runs on the Supabase Free plan. Free projects created on or after **3 June 2026** using the built-in mailer:

- cannot edit the auth email templates, which are locked to the default **link-only** forms (`{{ .ConfirmationURL }}`);
- deliver mail only to project team addresses, at most **2 emails per hour**.

Configuring **custom SMTP** (free on the Free plan, raising delivery to 30 emails/hour) or a **Send Email hook** unlocks the templates and real delivery to outside users.

Rather than depend on 6-digit code templates the project cannot edit, the app defaults to a **link-first** flow that matches what Supabase actually sends, while keeping the code-entry UI one build flag away.

**Building blocks**

| Component | Behaviour |
|---|---|
| `AuthConfig` (`lib/core/config/auth_config.dart`) | Declares scheme `smartkabari`, host `auth-callback`, redirect `smartkabari://auth-callback`, and `emailOtpEnabled = bool.fromEnvironment('AUTH_EMAIL_OTP')` (default `false`) |
| `android/app/src/main/AndroidManifest.xml` | Intent filter for `VIEW` + `DEFAULT` + `BROWSABLE` on `smartkabari://auth-callback`, `singleTop` launch mode |
| `main.dart` | `Supabase.initialize` with `AuthFlowType.pkce`, `detectSessionInUri: true`, and `pkceAsyncStorage: RecoveryAwarePkceStorage()` |
| `RecoveryAwarePkceStorage` (`lib/core/auth/recovery_pkce_storage.dart`) | Wraps the default PKCE storage. `resetPasswordForEmail` stores the verifier with a `/passwordRecovery` suffix; when GoTrue reads a `-code-verifier` value ending with that suffix during the exchange, the wrapper sets `PasswordRecoverySignal.pending = true` before the exchange completes, so a recovery link exchanged during cold-start initialization is not lost |
| `main.dart` override | If `PasswordRecoverySignal.pending` after initialization, overrides `passwordRecoveryActiveProvider` to `true` before the first frame |
| `app.dart` listener | Listens to `passwordRecoveryEventsProvider`; on an event during a running app, sets the recovery flag and navigates to `/reset-password` |
| `routeRedirect` | While recovery is active, every path except `/reset-password` redirects to `/reset-password`; "Cancel and sign out" clears the flag and sign out |
| `VerifyEmailScreen` | Link-first copy ("Open it on this phone…"), "Resend email" with a 60-second cooldown, and "I've opened the link" re-check. When `emailOtpEnabled` is true it additionally shows a 6-digit code field, "Verify email" and "Resend email" |
| `ForgotPasswordScreen` | Link-first: sends the reset link, offers "Resend email" (cooldown) and "Use a different email". With the flag on, also offers "Send reset code" and "Verify code" |
| `error_mapper.dart` | `email_not_confirmed`, `otp_expired` and `invalid_otp` messages adapt to `AuthConfig.emailOtpEnabled` |

```mermaid
sequenceDiagram
  participant U as User
  participant A as SmartKabari app
  participant SA as Supabase Auth
  U->>A: Sign up (name, phone, email, password, role)
  A->>SA: signUp(email, password, metadata, emailRedirectTo)
  SA-->>U: Confirmation email with link
  SA-->>A: No session yet (confirmation required)
  A->>U: Verify email screen (link-first)
  U->>A: Open smartkabari://auth-callback link on same phone
  A->>SA: PKCE exchange (detectSessionInUri)
  SA-->>A: Session + profile available
  A->>U: Customer shell (or Pending screen for collectors)
```

**Why link-first matters for this project**

- It works with the default locked templates on the Free plan — no template edits are required for the flow to function.
- Resend cooldown and "I've opened the link" re-check give clear recovery from expired or delayed emails.
- Cold-start recovery links are handled explicitly, which the stock SDK does not do because the recovery event fires before the widget tree listens.
- When the operator configures custom SMTP and adds `{{ .Token }}` to both templates, building with `--dart-define=AUTH_EMAIL_OTP=true` re-enables the 6-digit code fields with no code changes.

**Dashboard follow-up (operator, outside the app):** set the Site URL away from `localhost:3000`, add `smartkabari://auth-callback` to Redirect URLs, and configure custom SMTP or a Send Email hook before onboarding users outside the Supabase team.

### 6.10 Offline and Failure Behaviour

| Situation | Behaviour |
|---|---|
| Device goes offline | Repositories report mapped failure codes to `ConnectivityBus`. A `NETWORK`/`TIMEOUT` code flips the bus offline; any other server response proves the connection is alive. `OfflineBanner` (a live region with `Semantics`) appears at the top of the app |
| Connectivity returns | A successful response, or an explicit lightweight `ping()` against `${SUPABASE_URL}/auth/v1/health` (with a 4 s connect timeout and a "retrying" indicator), flips the bus online and increments an epoch; `ReconnectSignal` notifies and root data providers refetch automatically |
| A read refresh fails | Previously loaded data remains on screen; the banner or a retryable error explains the failure |
| A write is attempted offline | It fails with the mapped network message ("Can't reach SmartKabari. Check your internet and retry.") and a retry; **writes are never queued offline** |
| Realtime socket drops | Not treated as an error; screens keep the last value and refresh on pull-to-refresh, on resume, or via the manual refresh where offered |
| Non-retryable failure (e.g. not a participant, booking gone) | `ErrorState` hides the Retry button; guidance points back or to refresh where appropriate |
| Local storage unavailable | `SharedPreferencesSettingsRepository.load()` failure falls back to `AppSettings.fallback`; estimate draft failure falls back to an empty draft; settings save failures are handled gracefully |

### 6.11 Configuration and Environments

| Key | Where | Notes |
|---|---|---|
| `SUPABASE_URL` | `config/dev.json`, passed via `--dart-define-from-file` | `https://tvyfizasdwfexcgkixpd.supabase.co` |
| `SUPABASE_PUBLISHABLE_KEY` | same | Public by design, still never committed or hardcoded |
| `AUTH_EMAIL_OTP` | optional `--dart-define` or key in `config/dev.json` | Default `false` (link-first auth); set `true` only when custom SMTP and `{{ .Token }}` templates are configured |
| Theme choice, onboarding flags, alert preferences, estimate draft | `SharedPreferences` on the device | Managed by `SettingsController` and `EstimateDraftStore` |
| Android signing | git-ignored `android/key.properties` + keystore | Optional; release builds fall back to debug signing when absent |
| `.env`, `android/key.properties`, `*.jks`, `*.keystore`, `config/dev.json`, `Project Context*.json` | `.gitignore` | Never committed |

`Env` reads compile-time environment values (`String.fromEnvironment`). If either Supabase value is missing, `main.dart` runs `ConfigurationErrorApp` with instructions instead of silently falling back to any project.

---

---

## 7. Database Design

### 7.1 Design Conventions

| Concern | Rule applied across the schema |
|---|---|
| Money | Integer **paisa** (`1 PKR = 100 paisa`) in `integer`/`bigint` columns ending `_paisa`. Never `float` or `double` |
| Weight | Integer **grams** in columns ending `_grams`. Never `double` |
| Rounding | `round(grams × price_per_kg_paisa / 1000)` implemented as integer `(grams * price + 500) / 1000` (half-up) |
| Dates | `pickup_date` is a calendar `date`, never converted to UTC. Timestamps are `timestamptz` |
| Naming | `snake_case`; plural table names; `_at` for timestamps; `is_` for booleans; `p_` prefix for function parameters; `v_` for local variables |
| Keys | `uuid` primary keys with `gen_random_uuid()`; append-only logs (`material_prices`, `notifications`, `admin_audit_log`) use `bigint generated always as identity` |
| Enums | PostgreSQL enums for roles, account status and booking status; checked text for slots, notification kinds, support categories and statuses, and audit actions |
| Ownership | Business rows carry `customer_id` and/or `collector_id` (or `user_id`) referencing `profiles` |
| Deletion | No hard deletes of business records from the app. Cancellation is a status. Delete grants exist for no client role; the only `delete` inside an RPC is a customer deleting their own saved address |
| Functions | Every callable function is `SECURITY DEFINER`, `set search_path = ''`, fully qualified, and raises `P0001` with a stable business code |
| Migration discipline | Migrations are applied in filename order and are immutable after merge; fixes go forward in a new migration |

### 7.2 Entity–Relationship Diagram

```mermaid
erDiagram
  PROFILES ||--o{ BOOKINGS : "customer_id"
  PROFILES ||--o{ BOOKINGS : "collector_id"
  PROFILES ||--o{ TRANSACTIONS : "customer/collector"
  PROFILES ||--o{ SAVED_ADDRESSES : owns
  PROFILES ||--o{ NOTIFICATIONS : receives
  PROFILES ||--o{ SUPPORT_REQUESTS : submits
  PROFILES ||--o| ADMIN_USERS : "allowlisted as"
  BOOKINGS ||--|{ BOOKING_ITEMS : contains
  BOOKINGS ||--o| TRANSACTIONS : "settled by"
  BOOKINGS ||--o{ NOTIFICATIONS : "referenced by"
  MATERIALS ||--o{ BOOKING_ITEMS : "referenced by"
  MATERIALS ||--o{ MATERIAL_PRICES : "priced by"
  ADMIN_USERS ||--o{ ADMIN_AUDIT_LOG : "admin_id"
  PROFILES ||--o{ ADMIN_AUDIT_LOG : "target_user_id"

  PROFILES {
    uuid id PK
    user_role role
    text full_name
    text phone
    text city
    text area
    text avatar_path
    timestamptz avatar_updated_at
    account_status account_status
    timestamptz approved_at
    uuid approved_by
    text status_reason
    timestamptz status_updated_at
    timestamptz deletion_requested_at
  }
  MATERIALS {
    uuid id PK
    text slug UK
    text name
    text category
    text description
    bool is_active
    int sort_order
  }
  MATERIAL_PRICES {
    bigint id PK
    uuid material_id FK
    int price_per_kg_paisa
    timestamptz effective_from
    uuid created_by
  }
  BOOKINGS {
    uuid id PK
    text slip_no UK
    uuid customer_id FK
    uuid collector_id FK
    booking_status status
    text address_line
    text area
    text city
    date pickup_date
    text slot
    text notes
    bigint estimated_total_paisa
    bigint final_total_paisa
  }
  BOOKING_ITEMS {
    uuid id PK
    uuid booking_id FK
    uuid material_id FK
    int estimated_grams
    int actual_grams
    int price_per_kg_paisa
    bigint line_total_paisa
  }
  TRANSACTIONS {
    uuid id PK
    uuid booking_id FK
    uuid customer_id FK
    uuid collector_id FK
    bigint amount_paisa
    text method
    text receipt_no UK
    timestamptz paid_at
  }
  SAVED_ADDRESSES {
    uuid id PK
    uuid customer_id FK
    text label
    text address_line
    text area
    text city
  }
  NOTIFICATIONS {
    bigint id PK
    uuid user_id FK
    text kind
    text title
    text body
    uuid booking_id FK
    timestamptz read_at
  }
  SUPPORT_REQUESTS {
    uuid id PK
    uuid user_id FK
    text category
    text subject
    text message
    text status
    text admin_note
  }
  ADMIN_USERS {
    uuid user_id PK
    text note
  }
  ADMIN_AUDIT_LOG {
    bigint id PK
    uuid admin_id FK
    uuid target_user_id FK
    text action
    account_status old_status
    account_status new_status
    text reason
  }
```

### 7.3 Enumerated Types

```sql
create type public.user_role      as enum ('customer', 'collector');
create type public.account_status as enum ('pending', 'active', 'suspended');
create type public.booking_status as enum (
  'requested', 'accepted', 'in_progress', 'weighed', 'completed', 'cancelled'
);
```

| Domain value | Storage | Notes |
|---|---|---|
| Pickup slot | `text` with check `('morning', 'afternoon', 'evening')` | Kept as text so display labels live in Dart (`Morning · 9 am–12 pm`, etc.) |
| Material category | `text` check `('paper', 'plastic', 'metal', 'glass', 'e_waste', 'textile', 'rubber', 'battery', 'organic', 'construction')` | Enforced on `materials.category`; widened from five categories in migration `0015` |
| Notification kind | `text` check: `booking_requested`, `booking_accepted`, `booking_started`, `booking_weighed`, `booking_completed`, `booking_cancelled`, `account_approved`, `account_rejected`, `account_suspended`, `account_reactivated`, `support_update`, `system` | Only triggers insert notifications |
| Support category | `text` check `('account', 'pickup', 'payment', 'bug', 'other')` | |
| Support status | `text` check `('open', 'in_review', 'resolved')`, default `open` | |
| Audit action | `text` check `('approve', 'reject', 'suspend', 'reactivate')` | |

In Dart (`lib/domain/enums.dart`): `UserRole {customer, collector}`, `AccountStatus {pending, active, suspended}`, `PickupSlot {morning, afternoon, evening}`, and `BookingStatus {requested, accepted, inProgress, weighed, completed, cancelled}` with `wire`, `label`, `fromWire`, `isTerminal`.

### 7.4 Tables

#### `profiles`

One row per authenticated user, created by the `handle_new_user` trigger on `auth.users`.

| Column | Type | Constraints / default |
|---|---|---|
| `id` | `uuid` | PK, FK → `auth.users(id)` on delete cascade |
| `role` | `user_role` | not null, default `customer` |
| `full_name` | `text` | not null, 2–80 characters (trimmed) |
| `phone` | `text` | not null, matches `^(\+92\|0)3[0-9]{9}$` |
| `city` | `text` | not null, default `Islamabad` |
| `area` | `text` | nullable; when present 2–64 characters after trimming (widened from 40 in migration `0016`) |
| `avatar_path` | `text` | nullable; object key in the private `avatars` bucket (`<uid>/avatar-<ms>.jpg`), written only by `set_my_avatar` (0014) |
| `avatar_updated_at` | `timestamptz` | nullable; set by `set_my_avatar` and `clear_my_avatar` (0014) |
| `account_status` | `account_status` | not null; customers `active`, collectors `pending` (forced by trigger) |
| `approved_at` | `timestamptz` | nullable; set on approve/reactivate |
| `approved_by` | `uuid` | nullable, FK → `auth.users(id)` on delete set null |
| `status_reason` | `text` | nullable, 3–300 characters when present |
| `status_updated_at` | `timestamptz` | nullable |
| `deletion_requested_at` | `timestamptz` | nullable; set by `request_account_deletion`, cleared by `cancel_account_deletion` |
| `created_at`, `updated_at` | `timestamptz` | not null, default `now()`; `updated_at` maintained by trigger |

The trigger validates the phone, trims the name, defaults the role to `customer` if missing or invalid, and forces `collector → pending`. A missing/short name raises `NAME_REQUIRED`; an invalid phone raises `PHONE_INVALID`.

Profile-picture columns are written only by the two avatar RPCs: `set_my_avatar` accepts a path of at most 200 characters with no `..` segment and requires it to begin with `<uid>/` (otherwise `INVALID_PATH`), and both RPCs raise `NOT_FOUND` when the caller has no profile.

#### `materials`

| Column | Type | Constraints |
|---|---|---|
| `id` | `uuid` | PK |
| `slug` | `text` | unique, not null |
| `name` | `text` | not null |
| `category` | `text` | not null, check in `paper, plastic, metal, glass, e_waste, textile, rubber, battery, organic, construction` (widened in migration `0015`) |
| `description` | `text` | nullable |
| `is_active` | `boolean` | not null, default `true` |
| `sort_order` | `integer` | not null, default `0` |

#### `material_prices` (append-only price history)

| Column | Type | Constraints |
|---|---|---|
| `id` | `bigint` | identity PK |
| `material_id` | `uuid` | FK → `materials` on delete cascade |
| `price_per_kg_paisa` | `integer` | check 100 … 100,000,000 (Rs 1 to Rs 1,000,000 per kg) |
| `effective_from` | `timestamptz` | not null, default `now()` |
| `created_by` | `uuid` | nullable FK → `auth.users` |
| `created_at` | `timestamptz` | not null, default `now()` |

A price is never edited in place. Changing a rate means inserting a new row with a later `effective_from`; the "current" price is the row with the greatest `effective_from <= now()`.

#### `bookings`

| Column | Type | Constraints |
|---|---|---|
| `id` | `uuid` | PK, default `gen_random_uuid()` |
| `slip_no` | `text` | unique, not null, default `'SK-' \|\| YYMMDD \|\| '-' \|\| lpad(nextval('slip_no_seq'), 4, '0')` (`SK-YYMMDD-####`) |
| `customer_id` | `uuid` | not null, FK → `profiles` |
| `collector_id` | `uuid` | nullable, FK → `profiles` |
| `status` | `booking_status` | not null, default `requested` |
| `address_line` | `text` | not null, 10–160 characters |
| `area` | `text` | not null, 2–64 characters after trimming (widened in migration `0016`) |
| `city` | `text` | not null, default `Islamabad` |
| `pickup_date` | `date` | not null; at creation must be today … +14 days |
| `slot` | `text` | not null, check `morning, afternoon, evening` |
| `notes` | `text` | nullable, ≤ 300 characters |
| `estimated_total_paisa` | `bigint` | not null, ≥ 0 |
| `final_total_paisa` | `bigint` | nullable, ≥ 0 |
| `accepted_at`, `started_at`, `weighed_at`, `completed_at`, `cancelled_at` | `timestamptz` | nullable lifecycle timestamps |
| `created_at`, `updated_at` | `timestamptz` | not null, default `now()` |
| Table check | | `collector_id is null or collector_id <> customer_id` |

#### `booking_items`

| Column | Type | Constraints |
|---|---|---|
| `id` | `uuid` | PK |
| `booking_id` | `uuid` | FK → `bookings` on delete cascade |
| `material_id` | `uuid` | FK → `materials` |
| `estimated_grams` | `integer` | 100 … 500,000 |
| `actual_grams` | `integer` | nullable, 0 … 500,000 |
| `price_per_kg_paisa` | `integer` | not null — **the snapshot** taken at booking time |
| `line_total_paisa` | `bigint` | nullable until weighed |
| Unique | | (`booking_id`, `material_id`) |

#### `transactions`

| Column | Type | Constraints |
|---|---|---|
| `id` | `uuid` | PK |
| `booking_id` | `uuid` | **unique**, FK → `bookings` (one transaction per booking) |
| `customer_id`, `collector_id` | `uuid` | not null, FK → `profiles` |
| `amount_paisa` | `bigint` | ≥ 0 (server-copied from `bookings.final_total_paisa`) |
| `method` | `text` | not null, default and check `'cash'` |
| `receipt_no` | `text` | unique, not null, default `'SKR-' \|\| YYMMDD \|\| '-' \|\| lpad(nextval('receipt_no_seq'), 4, '0')` (`SKR-YYMMDD-####`) |
| `paid_at` | `timestamptz` | not null, default `now()` |

#### `admin_users` (migration 0012)

| Column | Type | Constraints |
|---|---|---|
| `user_id` | `uuid` | PK, FK → `auth.users(id)` on delete cascade |
| `note` | `text` | nullable, ≤ 200 characters |
| `created_at` | `timestamptz` | not null, default `now()` |

Seeded only through SQL. RLS lets a user read only their own row; there are no write grants. `is_admin()` checks for the caller's `auth.uid()` in this table.

#### `admin_audit_log` (migration 0012)

| Column | Type | Constraints |
|---|---|---|
| `id` | `bigint` | identity PK |
| `admin_id` | `uuid` | not null, FK → `auth.users(id)` on delete restrict |
| `target_user_id` | `uuid` | not null, FK → `auth.users(id)` on delete cascade |
| `action` | `text` | check `approve, reject, suspend, reactivate` |
| `old_status`, `new_status` | `account_status` | not null |
| `reason` | `text` | not null, trimmed length 3–300 |
| `created_at` | `timestamptz` | not null, default `now()` |

Append-only: the only write path is the `admin_review_collector` function, which inserts one row in the same transaction as the profile update. RLS lets only admins read it.

#### `saved_addresses` (migration 0013)

| Column | Type | Constraints |
|---|---|---|
| `id` | `uuid` | PK, default `gen_random_uuid()` |
| `customer_id` | `uuid` | not null, FK → `profiles(id)` on delete cascade |
| `label` | `text` | not null, trimmed 1–40 characters |
| `address_line` | `text` | not null, trimmed 10–160 characters |
| `area` | `text` | not null, trimmed 2–64 characters (widened in migration `0016`) |
| `city` | `text` | not null, default `Islamabad`, trimmed 2–40 characters |
| `created_at`, `updated_at` | `timestamptz` | not null, default `now()` |
| Unique | | (`customer_id`, `label`) |

At most 10 addresses per customer (enforced in `save_saved_address`). RLS lets a customer read only their own rows.

#### `notifications` (migration 0013)

| Column | Type | Constraints |
|---|---|---|
| `id` | `bigint` | identity PK |
| `user_id` | `uuid` | not null, FK → `profiles(id)` on delete cascade |
| `kind` | `text` | check among the 12 kinds listed in §7.3 |
| `title` | `text` | trimmed 2–120 characters |
| `body` | `text` | trimmed 2–500 characters |
| `booking_id` | `uuid` | nullable, FK → `bookings(id)` on delete set null |
| `read_at` | `timestamptz` | nullable |
| `created_at` | `timestamptz` | not null, default `now()` |

Rows are created only by `notify_booking_events` and `notify_account_status` triggers (or by `request_account_deletion` for its confirmation row). Owners read their rows via RLS and flip `read_at` via RPCs. The table is in the `supabase_realtime` publication.

#### `support_requests` (migration 0013)

| Column | Type | Constraints |
|---|---|---|
| `id` | `uuid` | PK, default `gen_random_uuid()` |
| `user_id` | `uuid` | not null, FK → `profiles(id)` on delete cascade |
| `category` | `text` | check `account, pickup, payment, bug, other` |
| `subject` | `text` | trimmed 3–120 characters |
| `message` | `text` | trimmed 10–1000 characters |
| `status` | `text` | not null, default `open`, check `open, in_review, resolved` |
| `admin_note` | `text` | nullable, ≤ 1000 characters |
| `created_at`, `updated_at` | `timestamptz` | not null, default `now()` |

An account-deletion request also inserts a `support_requests` row with category `account`, subject "Account deletion request" and the user's reason as the message. RLS lets the owner read their rows and admins read all rows.

#### Private storage bucket `avatars` (migration 0014)

Profile pictures live in Supabase Storage rather than in a table.

| Property | Value |
|---|---|
| Bucket | `avatars` |
| Visibility | Private (`public = false`); reads go through short-lived signed URLs |
| Size limit | 2 MB per object |
| Allowed types | `image/jpeg`, `image/png`, `image/webp` |
| Object key | `<uid>/avatar-<milliseconds>.jpg` (one current object per user; replacing picks a new timestamped key) |
| `storage.objects` policies | Four policies: owners insert/update/delete only under their own `<uid>/` prefix; any authenticated user may select within the bucket (signed-URL creation) |
| Client flow | Upload bytes to Storage with the user's JWT → call `set_my_avatar(path)` → on RPC failure delete the just-uploaded object as a rollback; the previous object is deleted best-effort after success |
| Removal | `clear_my_avatar()` then best-effort delete of the object; the UI falls back to initials |
| Display | `createSignedUrl(path, 3600)` — a one-hour signed URL cached per profile path; if signing fails the avatar falls back to initials |

The `profiles` row stores only the object key, never a public URL. Storage RLS and the RPC prefix check stop a user pointing their profile at another user's object, and the private bucket means viewing a picture requires an authenticated request that mints a signed URL.

### 7.5 Indexes

| Index | Definition | Serves |
|---|---|---|
| `bookings_customer_idx` | `(customer_id, created_at desc)` | Customer pickups ledger |
| `bookings_collector_idx` | `(collector_id, status)` | Collector active/history views |
| `bookings_open_idx` | `(pickup_date, created_at desc) where status = 'requested'` | Open jobs queue |
| `booking_items_booking_idx` | `(booking_id)` | Embedded items per booking |
| `material_prices_latest_idx` | `(material_id, effective_from desc)` | Current-price lookup |
| `transactions_collector_idx` | `(collector_id, paid_at desc)` | Earnings ledger |
| `profiles_collector_status_idx` | `(account_status, created_at desc) where role = 'collector'` | Admin review queue |
| `admin_audit_log_created_idx` | `(created_at desc, id desc)` | Audit log listing |
| `admin_audit_log_target_idx` | `(target_user_id, created_at desc)` | Per-account audit history |
| `saved_addresses_customer_idx` | `(customer_id, created_at desc)` | Saved address list |
| `notifications_user_created_idx` | `(user_id, created_at desc, id desc)` | Activity feed ordering |
| `notifications_unread_idx` | `(user_id) where read_at is null` | Unread badge count |
| `support_requests_user_idx` | `(user_id, created_at desc)` | "Your requests" history |
| `support_requests_status_idx` | `(status, created_at desc)` | Admin ticket queue (RPC) |

### 7.6 Views

`material_current_prices` is the only read model the catalogue needs, avoiding duplicated "latest price" logic in Dart. It is defined with `security_invoker = true`, so the caller's RLS and grants apply.

```sql
create or replace view public.material_current_prices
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

One row per active, currently priced material. Future-dated price rows are ignored until their `effective_from` passes.

### 7.7 Server Functions (RPCs)

All functions below are `security definer`, `set search_path = ''`, fully qualified, revoked from `public` and `anon`, and granted to `authenticated`. The single exception is `handle_new_user`, which runs as an `auth.users` trigger and is not executable by clients.

#### Core account and booking functions

| Function | Caller | Returns | Semantics and errors |
|---|---|---|---|
| `handle_new_user()` | Trigger on `auth.users` insert | trigger | Creates the `profiles` row from metadata; role default `customer`; collectors forced to `pending`; validates name (`NAME_REQUIRED`) and phone (`PHONE_INVALID`) |
| `create_booking(p_address_line, p_area, p_city, p_pickup_date, p_slot, p_notes, p_items jsonb)` | Active customer | `uuid` | Verifies the caller is an active customer (`FORBIDDEN`); validates address 10–160, area 2–64 (widened in 0016), date today..+14 (`INVALID_DATE`), slot (`INVALID_SLOT`), notes ≤ 300, items 1–8 unique with 100–500,000 g each (`INVALID_QUANTITY`); reads current prices (`PRICE_MISSING` if any is absent); inserts the booking with estimated total 0, inserts items with the snapshot price, updates the estimated total, returns the id. One transaction |
| `accept_booking(p_booking_id uuid)` | Active collector | `void` | Verifies an active collector (`COLLECTOR_NOT_ACTIVE`); single conditional `UPDATE … where id = … and status = 'requested' and collector_id is null`; if no row updated raises `BOOKING_ALREADY_TAKEN`; cannot accept own booking |
| `start_booking(p_booking_id uuid)` | Assigned active collector | `void` | Verifies an active collector (`COLLECTOR_NOT_ACTIVE`); locks the row, requires `collector_id = uid` (`NOT_PARTICIPANT`) and status `accepted` (`INVALID_STATE`); sets `in_progress` and `started_at` |
| `submit_weights(p_booking_id uuid, p_items jsonb)` | Assigned active collector | `bigint` final total (paisa) | Verifies an active collector (`COLLECTOR_NOT_ACTIVE`); locks the row, requires the booking to exist and be assigned to the caller (`NOT_PARTICIPANT`) and status `in_progress` (`INVALID_STATE`); requires a JSON array (not an object) whose material ids are **exactly** the booking's item set with no duplicates or omissions, valid non-negative integer grams and `≤ 500,000` (`INVALID_QUANTITY`); computes `line_total_paisa = (grams * price_per_kg_paisa + 500) / 1000`, sums `final_total_paisa`, stores actual grams and totals, sets `weighed` and `weighed_at`; returns the server total. Any client-sent amount is ignored because none is read |
| `confirm_booking(p_booking_id uuid)` | Owner customer | `void` | Locks the row; requires `customer_id = uid` (`NOT_PARTICIPANT`), status `weighed` and a non-null final total (`INVALID_STATE`); sets `completed` and `completed_at`; inserts one `transactions` row with `amount_paisa = final_total_paisa`, `method = 'cash'`, generated receipt number. The unique `booking_id` and state guard prevent a second transaction |
| `cancel_booking(p_booking_id uuid)` | Owner customer | `void` | Locks the row; requires owner (`NOT_PARTICIPANT`) and status `requested` or `accepted` (`INVALID_STATE`); sets `cancelled` and `cancelled_at` |
| `update_my_profile(p_full_name, p_phone, p_city, p_area)` | Any authenticated user | `void` | Updates only these four columns for `auth.uid()`; requires trimmed name 2–80, city 2–40, and an area that is either empty (clears it) or 2–64 characters after trimming (`INVALID_QUANTITY`), plus a valid phone (`PHONE_INVALID`); role, account status and all other columns are never writable through this function |
| `list_open_jobs()` | Active collector | table | Returns `id, slip_no, area, city, pickup_date, slot, item_count, total_grams, estimated_total_paisa, created_at` for bookings with `status = 'requested'`, `collector_id is null`, `customer_id <> uid` and `city` equal to the collector's city, newest first. No address, notes, customer id, name or phone. Raises `COLLECTOR_NOT_ACTIVE` for non-active callers |
| `get_open_job(p_booking_id uuid)` | Active collector | `jsonb` or `null` | Same reduced projection for one job, or `null` if it is no longer open/available |

#### Admin functions (migration 0012)

| Function | Caller | Returns | Semantics and errors |
|---|---|---|---|
| `is_admin()` | Any authenticated user | `boolean` | Stable SQL function: `exists (select 1 from admin_users where user_id = auth.uid())` |
| `admin_list_collectors(p_status text default null)` | Admin | table | Returns collector profiles joined with `auth.users` email and `email_confirmed_at`: `id, full_name, email, phone, city, area, account_status, email_verified, created_at, approved_at, approved_by, status_reason, status_updated_at`. Optional status filter must be `pending`, `active` or `suspended` (`INVALID_STATE`). Ordered pending → suspended → active, then newest first. Non-admins receive `FORBIDDEN` |
| `admin_review_collector(p_collector_id uuid, p_action text, p_reason text)` | Admin | `void` | Order of checks: admin (`FORBIDDEN`), non-null target (`NOT_FOUND`), not self (`FORBIDDEN`), action in `approve/reject/suspend/reactivate` (`INVALID_ACTION`), trimmed reason 3–300 (`INVALID_REASON`), target row locked `for update` and must be a collector (`NOT_FOUND`). Legal transitions: `approve` pending → active (sets `approved_at/by`); `reject` pending → suspended; `suspend` active → suspended; `reactivate` suspended → active. Any other state raises `INVALID_STATE`. Updates `account_status`, `status_reason`, `status_updated_at` and appends one `admin_audit_log` row in the same transaction |
| `admin_list_audit(p_limit integer default 50)` | Admin | table | Recent audit entries joined with admin and target labels, newest first, limited |

#### Platform enabler functions (migration 0013)

| Function | Caller | Returns | Semantics and errors |
|---|---|---|---|
| `save_saved_address(p_label, p_address_line, p_area, p_city, p_address_id uuid default null)` | Customer | `uuid` | Requires a customer profile (`FORBIDDEN`); trims inputs; field lengths — label 1–40, address 10–160, area 2–64, city 2–40 (`INVALID_QUANTITY`); duplicate label for the same customer (`DUPLICATE_LABEL`); on insert, maximum 10 addresses (`ADDRESS_LIMIT`); on update, the row must belong to the caller (`NOT_FOUND`) |
| `delete_saved_address(p_address_id uuid)` | Customer | `void` | Deletes only a row owned by `auth.uid()`; otherwise `NOT_FOUND` |
| `mark_notification_read(p_notification_id bigint)` | Owner | `void` | Sets `read_at = coalesce(read_at, now())` on a row owned by the caller; otherwise `NOT_FOUND` |
| `mark_all_notifications_read()` | Any authenticated user | `void` | Sets `read_at = now()` for all unread rows owned by the caller |
| `create_support_request(p_category, p_subject, p_message)` | Any profile | `uuid` | Requires a profile (`FORBIDDEN`); valid category (`INVALID_CATEGORY`); subject 3–120, message 10–1000 (`INVALID_QUANTITY`); at most 10 non-resolved tickets per user (`TOO_MANY_REQUESTS`) |
| `request_account_deletion(p_reason text)` | Any profile | `uuid` | Reason 10–1000 (`INVALID_QUANTITY`); no pending request (`ALREADY_REQUESTED`); sets `profiles.deletion_requested_at`, inserts an `account` support request with the reason, inserts a `support_update` notification, returns the request id |
| `cancel_account_deletion()` | Any profile | `void` | Clears `deletion_requested_at` for the caller; `NOT_FOUND` if no profile |
| `admin_list_support_requests(p_status text default null)` | Admin | table | Lists tickets with user name/email; optional status filter; non-admin `FORBIDDEN` |
| `admin_update_support_request(p_request_id uuid, p_status text, p_admin_note text)` | Admin | `void` | Admin only (`FORBIDDEN`); status in `open/in_review/resolved` (`INVALID_STATE`); note ≤ 1000 (`INVALID_QUANTITY`); locks the ticket (`NOT_FOUND` if missing); updates status and note; when the status changes to `resolved`, inserts a "Support request resolved" `support_update` notification for the owner (including the note when present) |

#### Profile avatar functions (migration 0014)

| Function | Caller | Returns | Semantics and errors |
|---|---|---|---|
| `set_my_avatar(p_path text)` | Any authenticated user | `void` | Requires the caller's profile row (`NOT_FOUND`); path must be non-empty, at most 200 characters, contain no `..` segment and start with `<uid>/` (`INVALID_PATH`); sets `profiles.avatar_path` and `avatar_updated_at = now()` |
| `clear_my_avatar()` | Any authenticated user | `void` | Requires the caller's profile row (`NOT_FOUND`); sets `avatar_path = null` and updates `avatar_updated_at` |

Both functions are `SECURITY DEFINER` with `set search_path = ''` and granted to `authenticated` only.

#### Trigger functions

| Function | Trigger | Effect |
|---|---|---|
| `notify_booking_events()` | `bookings_notify` after insert; `bookings_notify_status` after update of `status` | Inserts notifications for the customer and (where assigned) the collector: pickup requested; accepted (both sides); started; weighed; completed/payment recorded (both); cancelled (both) |
| `notify_account_status()` | `profiles_notify_account_status` after update of `account_status` | For collector rows only: pending → active = approved; pending → suspended = rejected; active → suspended = suspended; suspended → active = reactivated. Uses `status_reason` in the body when present |

Two sequences, `public.slip_no_seq` and `public.receipt_no_seq` (added in migration `0009`), supply the running four-digit suffix for the date-stamped `slip_no` and `receipt_no` column defaults: `SK-YYMMDD-####` and `SKR-YYMMDD-####`.

### 7.8 Booking State Machine

```mermaid
stateDiagram-v2
  [*] --> requested: create_booking (customer)
  requested --> accepted: accept_booking (active collector)
  requested --> cancelled: cancel_booking (owner customer)
  accepted --> in_progress: start_booking (assigned collector)
  accepted --> cancelled: cancel_booking (owner customer)
  in_progress --> weighed: submit_weights (assigned collector)
  weighed --> completed: confirm_booking (owner customer)
  completed --> [*]
  cancelled --> [*]
```

| From | To | Actor | Guard / RPC |
|---|---|---|---|
| — | `requested` | Active customer | `create_booking`: valid input, active materials all priced |
| `requested` | `accepted` | Active collector | `accept_booking`: `collector_id is null`, not own booking; otherwise `BOOKING_ALREADY_TAKEN` |
| `requested` | `cancelled` | Owner customer | `cancel_booking` |
| `accepted` | `in_progress` | Assigned collector | `start_booking` |
| `accepted` | `cancelled` | Owner customer | `cancel_booking` |
| `in_progress` | `weighed` | Assigned collector | `submit_weights`: exact item set, valid grams |
| `weighed` | `completed` | Owner customer | `confirm_booking`: final total exists, inserts one transaction |
| Any other transition | — | — | `INVALID_STATE` |

`completed` and `cancelled` are terminal. There is no un-cancel, no re-open and no hard delete; a new request is a new booking with a new slip number.

User-facing status labels (`BookingStatus.label`): `requested` → "Looking for a kabariwala", `accepted` → "Kabariwala assigned", `in_progress` → "Trip started", `weighed` → "Weights recorded", `completed` → "Completed", `cancelled` → "Cancelled".

### 7.9 Concurrency and Idempotency

| Race / misuse | Mechanism | Result |
|---|---|---|
| Two collectors accept the same booking at the same time | `accept_booking` is a single conditional `UPDATE … WHERE id = … AND status = 'requested' AND collector_id IS NULL RETURNING id`. PostgreSQL row locking lets exactly one transaction update the row; the other sees no row and raises `BOOKING_ALREADY_TAKEN` | One winner, one loser with a specific error |
| Double tap on "Send request" | `PrimaryButton` disables itself while loading; even a duplicate request would create two separate bookings (not a corruption) | One booking per tap; button blocks the second |
| Double confirm or concurrent confirm | `confirm_booking` locks the row, requires `weighed`; second call sees `completed` → `INVALID_STATE`. `transactions.booking_id` is unique as a belt-and-braces guard | Exactly one transaction and receipt |
| Duplicate start / weigh / cancel | State guard under row lock (`for update`) | Second call raises `INVALID_STATE` |
| Tampered weights payload | `submit_weights` compares the submitted id set to the booking's items, rejects duplicates/omissions, rejects out-of-range grams, ignores any client total | `INVALID_QUANTITY`; no partial write |
| Partial multi-row write | Every RPC runs in one transaction; any raised exception rolls back all inserts/updates in that call | No partial state |
| Admin double-click or stale queue | `admin_review_collector` locks the target row and checks the required current status for the action | `INVALID_STATE`; no duplicate audit row |
| Price changes between booking and weighing | Snapshot stored in `booking_items.price_per_kg_paisa` at creation | Existing bookings are unaffected by later rate changes |
| Notification duplication from triggers | `notify_booking_events` returns early when `status` is unchanged; account trigger returns early when `account_status` is unchanged | One notification per actual transition |

### 7.10 Row Level Security

RLS is enabled on every table in `public`. `auth.uid()` is wrapped as `(select auth.uid())` in policies for plan stability.

| Table | SELECT policy | INSERT / UPDATE / DELETE |
|---|---|---|
| `profiles` | Own row, **or** counterpart in a paired booking whose status is `accepted`, `in_progress`, `weighed` or `completed` | No grants; updates only through `update_my_profile` and admin RPCs |
| `materials` | Any authenticated user | None |
| `material_prices` | Any authenticated user | None |
| `material_current_prices` (view) | Any authenticated user (`security_invoker`) | — |
| `bookings` | `customer_id = uid OR collector_id = uid` | None |
| `booking_items` | Parent booking is visible (via RLS on `bookings`) | None |
| `transactions` | `customer_id = uid OR collector_id = uid` | None |
| `admin_users` | `user_id = uid` (own allowlist row only) | None |
| `admin_audit_log` | `public.is_admin()` | None |
| `saved_addresses` | `customer_id = uid` | None |
| `notifications` | `user_id = uid` | None |
| `support_requests` | `user_id = uid OR public.is_admin()` | None |
| `storage.objects` (bucket `avatars`, 0014) | Any authenticated user in the bucket (for signed URLs); owners read their own objects | Owners insert/update/delete only under their own `<uid>/` prefix; the bucket is private and served by short-lived signed URLs |

Collectors **cannot** read open jobs through the `bookings` table, because the raw row contains the street address and customer id. Open jobs are served only by `list_open_jobs()` and `get_open_job()`, which return a reduced projection after verifying the caller is an active collector.

The `avatars` bucket is private and has four policies on `storage.objects`: owner-scoped insert, update and delete under `<uid>/`, plus select for any authenticated user so the client can mint signed URLs. The audit script verifies the bucket and those policies (§7.17).

### 7.11 Grants Model

```sql
revoke all on all tables in schema public from anon, authenticated;
grant select on public.profiles, public.materials, public.material_prices,
  public.material_current_prices, public.bookings, public.booking_items,
  public.transactions to authenticated;
-- migration 0012 adds SELECT on admin_users, admin_audit_log
-- migration 0013 adds SELECT on saved_addresses, notifications, support_requests
-- migration 0014 grants execute on set_my_avatar, clear_my_avatar and adds
--   Storage policies on the avatars bucket (no new table grants)
-- migration 0016 restates execute grants for create_booking, update_my_profile,
--   save_saved_address after recreating them
-- no anon grants; no insert/update/delete grants for any client role
```

Function privileges are revoked from `public` and `anon` and granted individually to `authenticated` for each callable RPC. Trigger functions (`handle_new_user`, `notify_booking_events`, `notify_account_status`) are revoked from client roles. Because `is_admin()` is executed inside RLS policies and admin RPCs, it is executable by `authenticated`, but it only returns whether the caller is allowlisted and changes nothing.

### 7.12 Triggers, Notifications and Realtime

**Triggers**

- `handle_new_user` on `auth.users` after insert — creates the profile row.
- `profiles` `updated_at` maintenance trigger.
- `bookings_notify` (after insert) and `bookings_notify_status` (after update of `status`) → `notify_booking_events()`.
- `profiles_notify_account_status` (after update of `account_status`) → `notify_account_status()`.

**Notification generation**

| Event | Customer notification | Collector notification |
|---|---|---|
| Booking created | "Pickup requested" | — |
| Accepted | "Kabariwala assigned" | "Pickup accepted" |
| Trip started | "Trip started" | — |
| Weighed | "Weights recorded" (review and confirm) | — |
| Completed | "Pickup completed" (receipt ready) | "Payment recorded" |
| Cancelled | "Pickup cancelled" | "Pickup cancelled" (by customer), if assigned |
| Account approved / rejected / suspended / reactivated | — | Matching collector notification, including the admin's reason when present |
| Account deletion requested | "Deletion request received" (`support_update`) | — |

**Realtime publications**

- `bookings` — added in `0008_realtime.sql`; used by customer booking detail (`watchBooking`), pickups and collector screens for live status changes.
- `profiles` — added in `0012`; used by the pending-approval screen (`myProfileStreamProvider`) so approval flips the screen without manual refresh.
- `notifications` — added in `0013`; used by the Activity feed and unread badge.

Streams respect RLS. If a socket drops, the last value stays on screen and pull-to-refresh / resume / reconnect refresh restores it.

### 7.13 Migrations

Sixteen migrations exist in filename order. Migrations `0001`–`0013` were applied during the `v1.1.0` cycle, and `0014`–`0016` were applied on top of them by the operator on 23 December 2026 (operator-reported). Later migrations are strictly fix-forward; merged migrations are never edited.

| File | Lines | Contents |
|---|---|---|
| `0001_extensions_and_enums.sql` | 4 | Enums `user_role`, `account_status`, `booking_status`; extension setup |
| `0002_profiles_and_auth_trigger.sql` | 3 | `profiles`, `updated_at` trigger, `handle_new_user` trigger |
| `0003_materials_and_prices.sql` | 3 | `materials`, `material_prices`, current-price view |
| `0004_bookings_and_transactions.sql` | 3 | `bookings`, `booking_items`, `transactions`, slip/receipt number helpers |
| `0005_functions_booking_flow.sql` | 4 | create / accept / start / weigh / confirm / cancel functions |
| `0006_functions_read_models.sql` | 5 | `list_open_jobs`, `get_open_job`, `update_my_profile` |
| `0007_rls_and_grants.sql` | 7 | Enable RLS, policies, revoke/grant |
| `0008_realtime.sql` | 1 | Add `bookings` to the `supabase_realtime` publication |
| `0009_part_a_hardening.sql` | 543 | Consolidated, hardened versions of the core functions and policies (exact UUID validation, row locks, state-machine checks, profile visibility policy, open-job detail) |
| `0010_catalogue_alignment.sql` | 63 | Aligns the live catalogue with the eight seeded materials (including e-waste) |
| `0011_fix_list_open_jobs.sql` | 46 | Fixes a PL/pgSQL OUT-parameter `id` name collision in `list_open_jobs` |
| `0012_admin_review_and_verification.sql` | 309 | Phase 0: review metadata on `profiles`, `admin_users`, `admin_audit_log`, `is_admin()`, `admin_list_collectors`, `admin_review_collector`, `admin_list_audit`, `profiles` Realtime |
| `0013_platform_enablers.sql` | 656 | Phases 1–5: `saved_addresses`, `notifications` + triggers, `support_requests`, deletion workflow, admin support RPCs, notification Realtime |
| `0014_profile_avatars.sql` | 139 | Profile-picture columns on `profiles`, private `avatars` bucket (2 MB, jpeg/png/webp), four `storage.objects` policies, `set_my_avatar` / `clear_my_avatar` |
| `0015_catalogue_expansion.sql` | 280 | Widens `materials.category` to 10 categories, adds 70 new materials and their initial prices (only where no price exists) |
| `0016_area_length.sql` | 261 | Widens area to 2–64 (profiles nullable ≤ 64, bookings, saved addresses) and recreates `create_booking`, `update_my_profile`, `save_saved_address` |
| `seed.sql` | — | 78 materials across 10 categories + current prices (no auth users or bookings) |
| `security_audit.sql` | — | 10-check verification script in `supabase/tests/` |

### 7.14 Seed Data

`supabase/seed.sql` (254 lines) creates **78 active materials across 10 categories**, each with one current reference price. The original eight materials keep the prices chosen for the `v1.1.0` seed (their slugs are hyphenated in the file):

| Material | Slug | Category | Price (PKR/kg) | Paisa/kg |
|---|---|---|---|---|
| Newspaper | `newspaper` | paper | 30 | 3,000 |
| Cardboard | `cardboard` | paper | 22 | 2,200 |
| Plastic bottles (PET) | `plastic-bottles` | plastic | 60 | 6,000 |
| Hard plastic | `hard-plastic` | plastic | 35 | 3,500 |
| Aluminium | `aluminium` | metal | 320 | 32,000 |
| Iron / steel | `iron-steel` | metal | 90 | 9,000 |
| Glass bottles | `glass-bottles` | glass | 2 | 200 |
| E-waste | `e-waste` | e_waste | 150 | 15,000 |

Migration `0015_catalogue_expansion.sql` appends 70 further materials and their prices, grouped as follows:

| Category | Materials | Examples (slug) |
|---|---:|---|
| paper | 9 | `office-paper`, `magazines-books`, `tetra-pak`, `pulp-trays` |
| plastic | 12 | `hdpe-containers`, `ldpe-film`, `pvc-pipe`, `polystyrene`, `plastic-drums` |
| metal | 15 | `copper-wire`, `brass`, `stainless-steel`, `tin-cans`, `rebar`, `auto-scrap` |
| glass | 5 | `glass-jars`, `broken-glass`, `sheet-glass`, `mirror-glass` |
| e_waste | 11 | `circuit-boards`, `cables-wires`, `mobile-phones`, `laptops-computers`, `ups-inverters` |
| textile | 7 | `cotton-rags`, `denim`, `synthetic-fabric`, `jute-bags`, `carpets-rugs` |
| rubber | 5 | `tyres`, `tyre-tubes`, `rubber-mats`, `footwear`, `rubber-hose` |
| battery | 4 | `lead-acid-battery`, `ups-battery`, `lithium-ion-battery`, `dry-cell-battery` |
| organic | 6 | `kitchen-waste`, `garden-waste`, `used-cooking-oil`, `timber`, `sawdust` |
| construction | 4 | `bricks`, `concrete-rubble`, `ceramic-tiles`, `marble-offcuts` |

Prices are plausible, operator-reviewed demo values, not a market feed; the UI labels them "Reference price". Migration `0015` inserts a default price for a new material only when no price row exists for it, so re-running the seed never rewrites a rate the operator has since changed; the original eight rows are untouched. Battery descriptions carry the safety note "Keep intact, tape terminals, do not puncture.", and organic materials note "sealed container" handling. The seed does not create auth users, bookings or transactions; those come from real sign-ups and use. The live project is still at the `v1.1.0` seed (eight materials) until `0015` and the updated seed are applied — see §16.3.

### 7.15 Money, Weight and Rounding Rules

- All arithmetic uses Dart 64-bit `int` and PostgreSQL `integer`/`bigint`. No floating point is used for money.
- **Line total:** `line_total_paisa = (grams * price_per_kg_paisa + 500) / 1000` (integer division = round half-up). Implemented once in SQL (`submit_weights`, `create_booking`) and once in Dart (`Pricing.lineTotalPaisa` in `lib/core/pricing/estimate.dart`) for the local estimate, with the same test cases.
- **Estimated total:** sum of line totals using the current price at booking time, computed by `create_booking` and stored on `bookings.estimated_total_paisa`.
- **Final total:** sum of line totals from actual grams and snapshot prices, computed by `submit_weights` and stored on `bookings.final_total_paisa`.
- **Money display:** `Rs 1,240` when paisa is zero, otherwise `Rs 1,240.50`; comma grouping; no `.00` on whole rupees.
- **Weight input:** kilograms with up to three decimals; converted with `(kg * 1000).round()`.
- **Weight display:** `9.6 kg`, `17 kg` (trailing `.0` dropped), `0.5 kg`.
- Example: 10,000 g newspaper at 3,000 paisa/kg → `(10000 × 3000 + 500) / 1000` = 30,000 paisa = Rs 300.

### 7.16 Privacy and Retention

- `profiles` stores no address. A street address lives on the booking and is visible only to its customer and its assigned collector.
- Phone numbers are never returned by `list_open_jobs` or `get_open_job`.
- A profile picture is optional. It is stored in the private `avatars` bucket (JPEG/PNG/WebP, at most 2 MB) under the owner's `<uid>/` folder; any signed-in user can view it through a one-hour signed URL, and removing it clears `avatar_path` so the UI shows initials. Weigh proof photos and documents are not collected.
- Customer name and phone appear to the assigned collector after acceptance (the `profiles` RLS counterpart rule for paired bookings); the collector's name and phone appear to the customer once assigned.
- No analytics SDK, crash reporter, ad SDK or third-party tracker is included.
- Completed and cancelled bookings are retained for history. There is no automatic deletion in v1/v1.1. Account deletion is a request workflow for support, not an immediate delete.
- Sign-out clears the local session; it does not delete server data.

### 7.17 Security Audit

`supabase/tests/security_audit.sql` (105 lines) runs ten checks after every migration:

1. RLS is enabled on every table in `public`.
2. No `INSERT`/`UPDATE`/`DELETE` table grants exist for `anon` or `authenticated`.
3. No `anon` execute grants exist on functions in `public`.
4. No RLS-enabled table is missing a policy.
5. `material_current_prices` keeps `security_invoker = true`.
6. The seed reports 78 active materials and 78 priced materials (updated in `0015`; the live `v1.1.0` run checked 8).
7. Every price is inside the allowed range.
8. Every hardened RPC — the Phase 1–5 functions plus `set_my_avatar` and `clear_my_avatar` — is `SECURITY DEFINER` with a fixed `search_path` and no `anon` execute grant.
9. Saved addresses, notifications and support requests have RLS enabled.
10. The private `avatars` bucket exists (not public, 2 MB limit, jpeg/png/webp) and the `storage.objects` policies for it are present.

The live audit run on 21 December 2026 passed **9/9** against migrations through `0013` and the eight-material seed. The updated ten-check script was run against the live project by the operator after `0014`–`0016` and the expanded seed were applied on 23 December 2026; the output is not archived in the repository.

---

---

## 8. UI/UX Design

### 8.1 Design Concept — Kraft Ledger

The interface is designed to feel like a **carefully kept paper ledger in a scrap shop**: warm paper, dark ink, one moss-green action colour, ochre stamps, mono numerals, hairline rules and perforated receipts. It is deliberately not a default Material template.

**The five signature elements**

1. **Paper ground.** The app background is `#F5F1E7` with a barely visible procedural grain (a custom painter drawing low-opacity ink dots). Cards are `#FFFDF8` with a 1 px `#DAD0BD` rule and no soft blurred shadow.
2. **Ledger rows.** Label on the left, mono value on the right, separated by a hairline divider. Used for prices, booking items, totals and earnings.
3. **Weigh slip.** A receipt-shaped card with a dotted perforation line, `SLIP NO` in mono, the item table and a double rule above the total (`WeighSlipCard`, `PerforatedDivider`).
4. **Rubber stamps.** Status chips rendered as slightly rotated outlined stamps in mono uppercase: `REQUESTED`, `ACCEPTED`, `IN PROGRESS`, `WEIGHED`, `COMPLETED`, `CANCELLED`. Every stamp includes an icon and text, never colour alone (`StampChip`).
5. **Tactile primary button.** Forest/moss fill with white text, hard 2 px offset forest-deep shadow (blur 0, light theme only — removed in dark); on press it translates 2 px and the shadow collapses over 120 ms.

**Typography** uses a deliberate triple stack: **Fraunces** for display titles and hero totals, **Inter Tight** for UI and body text, and **IBM Plex Mono** for labels, statuses, weights and money rows. No fourth family is used.

**Kraft Ledger 2.0 (post-`v1.1.0`).** The redesign anchors the palette to the SmartKabari logo: forest `#0B4A26`, leaf `#128309` and lime `#78CA10` accent the warm paper and dark ink. Android launcher icons (adaptive plus legacy, five densities) and an Android 12+ splash are generated from the logo by `tools/generate_brand_assets.py`; the logo emblem is bundled under `assets/brand/` and drawn with `BrandMark` on Welcome and in the Dev Gallery. Shared widgets (cards, buttons, `StatusBanner`, `SegmentedControl`, `StampChip`, `ActionGrid`, `ProfileAvatar`, the area picker) were reworked on the same tokens without changing the two-role flows.

**Anti-slop rules applied during review**

| Banned | Used instead |
|---|---|
| Purple/blue gradients, glassmorphism | Flat paper surfaces, one moss accent |
| Emoji as icons | Material vector icons, 24 dp, one visual weight |
| Default Material purple theme | `AppTheme` built from the Kraft Ledger tokens |
| Radius 20–32 on everything | 4 for controls, 8 for cards, 12 top-only for sheets |
| Soft blurred shadows on cards | 1 px rules; hard 2 px shadow only on primary buttons |
| Centred marketing hero with three feature cards | Left-aligned editorial headers and data rows |
| Fake testimonials, fake statistics, stock eco photos | Real seeded data, typographic composition, honest empty states |
| Confetti, bouncy springs, infinite background motion | 120–240 ms purposeful transitions, reduced-motion aware |
| Placeholder-only form labels | Visible labels above every field |
| `Rs` with decimals everywhere | Whole rupees without `.00`; decimals only when paisa is non-zero |

### 8.2 Design Tokens

The palette lives in `lib/core/theme/app_colors.dart`, with light and dark sets; `AppTheme` maps them into a `ThemeExtension` so feature code never branches on brightness.

**Light palette**

| Token | Hex | Use |
|---|---|---|
| `paper` | `#F5F1E7` | App background |
| `paperRaised` | `#FFFDF8` | Cards, sheets, inputs |
| `paperSunken` | `#EFE9DC` | Recessed / grouped areas |
| `ink` | `#14201A` | Primary text, borders, icons |
| `inkSoft` | `#44524A` | Secondary text |
| `inkMuted` | `#66736A` | Captions, metadata |
| `rule` | `#DAD0BD` | Hairline dividers, input borders |
| `ruleStrong` | `#B7AA92` | Emphasised divider |
| `forest` (alias `moss`) | `#0B4A26` | Primary action (logo forest), success |
| `forestDeep` (alias `mossDeep`) | `#033A1A` | Pressed / active, hard shadow |
| `leaf` | `#128309` | Brand leaf-green accents |
| `leafSoft` | `#E6F4E6` | Leaf tint |
| `lime` | `#78CA10` | Logo lime accent |
| `mossSoft` | `#DCEFE0` | Success tint |
| `onForest` | `#FFFFFF` | Text/icons on forest fills (selected segments, buttons) |
| `ochre` | `#B4740A` | Accent underline, stamp borders (not small text) |
| `ochreInk` | `#8A5A00` | Accent text |
| `ochreSoft` | `#F2E3C4` | Warning tint |
| `kraft` | `#E9DCC3` | Decorative blocks, tab bar base |
| `rust` | `#A33A24` | Destructive, error |
| `rustSoft` | `#F3DDD6` | Error tint |
| `teal` | `#2C5F63` | Weighed / info |
| `tealSoft` | `#DCE8E8` | Info tint |

**Dark palette**

| Token | Hex |
|---|---|
| `night` | `#0E130F` |
| `nightRaised` | `#161D18` |
| `nightSurface` | `#121914` |
| `paperText` | `#EDF2EC` |
| `textSoft` | `#B8C4BA` |
| `textMuted` | `#8E9B91` |
| `nightRule` | `#2A342D` |
| `nightRuleStrong` | `#3B473F` |
| `nightPrimary` | `#2FBF63` |
| `nightPrimaryDeep` | `#B7E2BF` |
| `nightPrimarySoft` | `#17301E` |
| `nightLeaf` | `#78CA10` |
| `nightLeafSoft` | `#17301E` |
| `nightOnPrimary` | `#06170D` |
| `nightKraft` | `#2A2F27` |
| dark `lime` | `#9BEA2A` |
| `ochreLight` | `#E8B65E` |
| `rustLight` | `#E68E77` |
| `tealLight` | `#8CC3C7` |

In dark mode the primary button uses `nightPrimary` with `nightOnPrimary` text, primary text is `paperText` on `night`, derived tints are darkened (`ochreSoft` `#332A18`, `kraft` `#2A2F27`, `rustSoft` `#3A241F`, `tealSoft` `#1F3032`), the hard button shadow is removed, and grain opacity is reduced. `KraftColors.isDark` is derived from the paper luminance (< 0.2). Both themes are first-class and tested, including palette and contrast assertions in `test/core/theme_test.dart`.

**Space, radius, elevation, motion** (`lib/core/theme/app_tokens.dart`)

| Token group | Values |
|---|---|
| Spacing | 4, 8, 12, 16, 24, 32, 48 |
| Radius | `xs` 2, `sm` 4 (controls), `md` 8 (cards), `lg` 12 (sheet tops only) |
| Elevation | Cards: none. Primary button: hard `Offset(2, 2)` forest-deep shadow with `blurRadius: 0` in light mode only (`KraftColors.hardShadow`; empty in dark) |
| Durations | `durationFast` 120 ms, `durationBase` 180 ms, `durationSlow` 240 ms |
| Curves | `easeOutCubic` enter, `easeInCubic` exit |

`motionDuration(context, base)` returns `Duration.zero` when `MediaQuery.disableAnimationsOf(context)` is true, so every shared animated interaction respects reduced motion. Text scaling is respected throughout: layouts use `Wrap` / `Flexible`, and no text is below 12 sp.

### 8.3 Typography and Fonts

| Role | Family / weight | Size / height | Extra |
|---|---|---|---|
| `display` | Fraunces 600 | 34 / 40 | letterSpacing −0.5 |
| `h1` | Fraunces 600 | 28 / 34 | — |
| `h2` | Fraunces 600 | 22 / 28 | — |
| `title` | Inter Tight 600 | 18 / 24 | — |
| `body` | Inter Tight 400 | 15 / 22 | — |
| `bodyStrong` | Inter Tight 500 | 15 / 22 | — |
| `label` | IBM Plex Mono 500 | 12 / 16 | uppercase, tracking 1.2 |
| `caption` | Inter Tight 400 | 12 / 16 | — |
| `moneyXl` | Fraunces 600 | 40 / 44 | tabular figures |
| `money` | IBM Plex Mono 500 | 15 / 20 | tabular figures |

All three families are bundled as static assets in `assets/fonts/` and declared in `pubspec.yaml` (`Fraunces.ttf`, `InterTight.ttf`, `IBMPlexMono-Regular.ttf`, `IBMPlexMono-Medium.ttf`). No runtime font fetching is used, so the app renders identically offline. Font licences are kept under `assets/licenses/`.

**Icons:** the master specification named `phosphor_flutter`, but version 2.1.0 no longer compiles on Flutter 3.50 because `IconData` is final. The shipped app uses Material vector icons with matching semantic names, 24 dp (20 dp inside dense rows), and the tight stroke style of the rest of the UI. This is a recorded deviation (§16.2).

### 8.4 Component Library

Shared widgets live in `lib/core/widgets/widgets.dart` and `offline_banner.dart`; feature-specific widgets stay inside their feature folders. Feature screens compose these rather than styling raw `Container` or `ElevatedButton` instances.

**Layout and navigation**

| Widget | Purpose |
|---|---|
| `PaperScaffold` | Paper background with procedural grain, safe area, optional app bar, bottom bar and padding |
| `PageHeader` | Screen-level kicker, Fraunces title, optional subtitle, back button and trailing action |
| `AppCard` | Raised paper card with hairline rule, consistent padding and optional onTap |
| `SectionHeader` | Mono uppercase kicker + Fraunces title, optional action link |
| `ActionGrid` / `ActionTile` | Equal-width quick-action tiles (icon, label, optional badge/hint); Home uses a 2×3 grid |
| `FilterChipRow` | Horizontally scrollable filter/segment chips |
| `BrandMark` | Logo emblem / hero / wordmark from `assets/brand/`, plus the tagline "Turn your waste into value" |
| `LedgerTabBar` / `LedgerTabItem` | Custom 4-tab bottom bar with icon, label and ochre active underline |
| `PerforatedDivider` | Dotted/dashed rule painter used in slips and receipts |
| `showLedgerSheet` | Themed bottom sheet helper (paper surface, 12 radius top, 45% scrim) |

**Actions and inputs**

| Widget | Purpose |
|---|---|
| `PrimaryButton` | Moss filled button with hard shadow, press translation, loading spinner and disabled state while loading; minimum height 48 |
| `SecondaryButton` | Outlined 1.5 px ink or rust (`danger`) button |
| `AppTextField` | Visible label, focus ring, helper/error text below, optional password toggle, semantics label |
| `AppDropdownField` | Read-only field look-alike that opens a picker sheet, with label, value/hint and error text |
| `KgField` | Kilograms input with up to 3 decimals, mono `kg` suffix, converts to integer grams, 100–500,000 g default range |
| `AreaDropdown` / `showAreaPicker` | Searchable area picker (271 Islamabad areas in six groups, typed "Other" limited to 2–64 characters) with semantics label; `AreaPickerSheet` backs both the form field and the Jobs filter |
| `SlotPicker` | Horizontal date choice (today … +14) and three time-window chips; scales height with text scaling |
| `SegmentedControl<T>` | Generic two-or-more segment switch (pickups Active/Completed, admin tabs, earnings periods, profile Appearance); supports a dense variant and a `semanticLabel` |
| `showAppSnack` | Themed snackbar with error variant |
| `showConfirmDialog` | Destructive/confirm dialog returning `Future<bool>` |

**Data display**

| Widget | Purpose |
|---|---|
| `MoneyText` / `MoneyStyle` | Formats paisa as `Rs 1,240` / `Rs 1,240.50` in hero, body or mono style with tabular figures |
| `PriceTag` | `Rs 30/kg` in mono |
| `LedgerRow` | Label/value row with hairline divider, optional leading icon and strong emphasis |
| `StampChip` | Rotated outlined status stamp with icon + uppercase label; `StampChip.account` renders PENDING / ACTIVE / SUSPENDED for profiles |
| `WeighSlipCard` | Receipt-shaped container with slip header and perforation |
| `ReceiptCard` | Complete cash receipt layout |
| `BookingTimeline` | Six-state progress timeline with the current step highlighted and per-step semantics |
| `SkeletonBox` / `SkeletonCard` / `LoadingBlock` | Static loading skeletons (no looping shimmer) |
| `EmptyState` | Icon, title, specific message and optional action |
| `ErrorState` | Mapped failure message with Retry only when `failure.isRetryable`; semantics live region |
| `ProfileAvatar` | Circular avatar with network image (signed URL), initials fallback, optional camera badge and upload spinner |
| `InfoNote` | Helper/disclaimer band with icon |
| `StatusBanner` / `BannerTone` | Inline info / success / warning / error banner with optional title, icon and action label/callback |
| `OfflineBanner` | App-wide offline live region with a "Retry" action and periodic health ping while offline |

**Feature widgets**

| Feature | Widget |
|---|---|
| Catalog | `MaterialRow`, `CategoryChips`, shared `category_meta.dart` (labels, icons, safety notes, curated price strip) |
| Estimate | `EstimateLineTile`, `MaterialPickerSheet` |
| Request | `SummaryBlock` |
| Pickups | `PickupCard` |
| Booking | `ItemLedger` |
| Collector | `JobCard`, `NextActionChip`, `WeightLine` |
| Notifications | `NotificationBell` (unread badge + semantic label "Activity, N unread") |
| Admin | `AdminEntryButton` |
| Auth | Shared `auth_widgets.dart` (password fields, error banner, resend button with cooldown) |
| Onboarding | Welcome composes `BrandMark`; walkthrough uses shared buttons and typography |

Usage rules: one primary CTA per screen; secondary actions below or as text links; all tappables at least 48×48 dp; `Semantics` labels on icon-only controls and live regions for banners and status messages.

### 8.5 Information Architecture

```mermaid
flowchart TD
  W["Welcome / Walkthrough"] --> L["Login / Sign up"]
  L --> V["Verify email / Forgot password / Reset password"]
  L --> G{"Role & account status"}
  G -->|"collector pending"| P["Pending approval"]
  G -->|"suspended"| S["Suspended"]
  G -->|"customer active"| CH["Customer shell"]
  G -->|"collector active"| KH["Collector shell"]

  CH --> CHome["Home"]
  CH --> CCat["Rates (Catalogue)"]
  CH --> CPick["Pickups"]
  CH --> CProf["Profile"]

  CHome --> Est["Estimate"]
  CHome --> Req["Request pickup"]
  CHome --> CAddr["Saved addresses"]
  CHome --> CAct["Activity"]
  Est --> Req --> CBook["Booking detail"]
  CPick --> CBook
  CBook --> Rec["Receipt"]
  CCat --> CMat["Material detail"] --> Est

  KH --> KJobs["Jobs"]
  KH --> KAct["Active"]
  KH --> KEarn["Earnings"]
  KH --> KProf["Profile"]
  KJobs --> KJob["Job detail"]
  KJob --> KWeigh["Weigh pickup"]
  KAct --> KWeigh

  CProf --> Shared["Activity · Saved addresses · Support · Help & FAQ · Legal · Admin review (if allowlisted)"]
  KProf --> Shared
```

Customer tabs: **Home · Rates · Pickups · Profile**.
Collector tabs: **Jobs · Active · Earnings · Profile**.

Bottom navigation appears only on tab roots and their in-shell children. Focused flows (estimate, request, booking detail, receipt, job detail, weigh, saved addresses, support, activity, admin) are full-screen pages with a back affordance. The header of the customer home and the collector Jobs screen carries a notification bell with an unread count; Profile also links to the full Activity feed with its unread count.

### 8.6 Navigation and Shells

- **Customer shell** (`CustomerShell`) and **collector shell** (`CollectorShell`) are `StatefulShellRoute.indexedStack` branches, so each tab keeps its own navigation state.
- The tab bar is the custom `LedgerTabBar`, not Material `NavigationBar`, to preserve the ledger look and the ochre active underline.
- **Role home routes** (`Profile.homeRoute`): `pending → /pending`, `suspended → /suspended`, active collector → `/collector/jobs`, active customer → `/customer/home`.
- **Post-action navigation:** creating a request navigates to the booking detail with `?created=1` to show a success banner; accepting a job opens the job/weigh flow; confirming shows the receipt action; taps in Activity navigate to the related pickup detail, receipt or collector active jobs depending on role and notification kind.
- **State handoff:** `state.extra` passes the selected material list from catalogue/material detail to Estimate, and from Estimate to Request pickup; the estimate draft is also persisted locally.
- **Deep links:** `smartkabari://auth-callback` is registered in the Android manifest and handled by Supabase PKCE exchange; recovery links route to `/reset-password`.

### 8.7 Accessibility

Accessibility was treated as a per-screen requirement and checked in widget tests and, for the original screens, on a device.

| Requirement | Implementation |
|---|---|
| 48×48 dp touch targets | Buttons use `minimumSize` of 48 height/width; icon buttons in the offline banner, stamp chips and tabs enforce 48 dp |
| Icon-only controls labelled | `Semantics` labels on the notification bell, password visibility toggle, copy actions, back/close buttons |
| Status not conveyed by colour alone | `StampChip` and `BookingTimeline` combine icon, text and colour; `StatusBanner` includes icon and text |
| Live regions | `OfflineBanner`, `ErrorState`, banners and important status areas are marked `liveRegion: true` |
| Form fields | Visible labels above fields, helper text, errors below the field, semantics labels for dropdowns and Kg fields, focus on the first invalid field where applicable |
| Weighing steps | The 3-step Trip → Weigh → Confirm progress exposes "Step N of 3: label" semantics |
| Retry only when useful | `ErrorState` shows a Retry button only when the failure is retryable |
| 200% text scale | Tested in widget tests for request, weigh, earnings, profile and others; `KgField`, `SlotPicker`, chips and buttons use flexible layouts |
| Reduced motion | `motionDuration` returns zero when animations are disabled |
| Contrast | Light and dark palettes chosen to meet 4.5:1 for text and 3:1 for large text (muted ink, ochre-ink, moss on paper, and light variants on night) |
| No hover/long-press-only actions | All actions are visible buttons, tiles or explicit links |

### 8.8 Motion and Feedback

| Interaction | Motion |
|---|---|
| Primary button press | Label translates 2 px, hard shadow collapses, 120 ms (`durationFast`) |
| Tab switch | `LedgerTabBar` selection underline and colour animate at base duration |
| Bottom sheet | Slides up with 45% ink scrim (theme `showLedgerSheet`) |
| Loading | Static skeleton blocks after the async gap; no infinite shimmer on dashboards |
| Snackbar | Themed snackbar via `showAppSnack`; auto-dismiss |
| Screen changes | go_router default page transitions; no custom looping or decorative motion |
| Reduced motion | All shared animations collapse to `Duration.zero` when `MediaQuery.disableAnimationsOf` is true |

### 8.9 Dark Mode

Dark mode is implemented from the same token names via a `ThemeExtension`; feature screens never check brightness. `AppTheme.dark` is selected through `MaterialApp(themeMode: …)` from `SettingsController`. The default is `AppThemePreference.system`; the user can choose System, Light or Dark under Profile → Appearance, stored on the device. Both themes are exercised by screenshot tests and widget tests.

### 8.10 Copy and Voice

- Plain, calm and specific. No exclamation marks, no emoji, never "Oops".
- Local nouns are used deliberately: *kabariwala*, *pickup*, *reference price*, *slip*, *weigh slip*, *ledger*.
- Money is written `Rs 1,240` or `Rs 37.50`; weights `9.6 kg`, `17 kg`.
- Status labels: *Looking for a kabariwala*, *Kabariwala assigned*, *Trip started*, *Weights recorded*, *Completed*, *Cancelled*.
- Errors state the cause and the next step: "We couldn't load today's rates. Check your connection and try again." "Another kabariwala accepted this pickup first."
- Empty states explain what will appear and what to do: "No pickups yet. Estimate your scrap to get started." "Accepted pickups will appear here."
- The estimate is always labelled as an estimate: "Estimate only — the final amount is calculated by the server after weighing…" and receipts say "Price locked at booking. Payment was cash on pickup."

### 8.11 Branding and Launcher Icon

Branding is derived from the SmartKabari logo and regenerated by the checked-in `tools/generate_brand_assets.py`:

- **Palette.** The logo's forest `#0B4A26`, deep forest `#033A1A`, leaf `#128309` and lime `#78CA10` anchor the Kraft Ledger 2.0 light and dark palettes (§8.2).
- **Brand assets.** `assets/brand/` holds `logo_emblem.png` (the logo tile with the wordmark erased), `logo_full.png` and `logo_full_1024.png`. `BrandMark` (emblem, hero, wordmark) draws them on Welcome and in the Dev Gallery, alongside the tagline "Turn your waste into value".
- **Launcher icon.** Adaptive icon (`mipmap-anydpi-v26/ic_launcher.xml`) with foreground PNGs and legacy `ic_launcher.png` in `mipmap-mdpi`, `hdpi`, `xhdpi`, `xxhdpi` and `xxxhdpi`; background `#033A1A` (forest deep) declared as `ic_launcher_background` in `values/colors.xml`.
- **Splash.** Android 12+ uses `values-v31/styles.xml` and `values-night-v31/styles.xml` with `windowSplashScreenBackground` paper `#F5F1E7` (light) or night `#0E130F` (dark) and `windowSplashScreenAnimatedIcon` `@mipmap/ic_launcher`; earlier Android uses `drawable*/launch_background.xml` with `ic_splash_logo` in five densities and the same day/night background colours.
- The icons, splash images and brand exports are committed as PNG/XML resources and replace the default Flutter icon in both debug and release builds; re-running the script rebuilds every density from the source logo.

### 8.12 Screenshots and Visual Evidence

`docs/screenshots/` contains **58 PNGs** captured from the installed `v1.0.0` release APK on an API 34 emulator against the live Supabase project, before the Phases 0–6 additions:

- Light and dark captures for Login, Customer home, Catalogue, Material detail, Estimate, Request pickup, Pickups, Booking detail, Customer profile, Collector open jobs, Job detail, Weigh accepted, Weigh input, Weigh recorded, Active jobs, Earnings, Receipt and Collector profile.
- Evidence captures: mapped login error (`24-login-error-light.png`), booking detail weighed/completed states, and TalkBack focus rings on home, booking detail, collector jobs and weigh.
- 200% text-scale captures for request (top and CTA) and weigh (top, CTA, dark).

The full index is in [Appendix E](#appendix-e---screenshot-index). Screens added in `v1.1.0` (Welcome, Walkthrough, Verify email, Forgot/Reset password, Activity, Saved addresses, Support, Help, Legal, Admin review, Settings section in Profile) and the post-`v1.1.0` Kraft Ledger 2.0 redesign (logo palette and widgets, area picker, expanded catalogue, profile pictures, launcher icon and splash) are covered by widget tests and static review but **do not yet have device screenshots** — see §12.11.

---

---

## 9. Screen-by-Screen Documentation

This chapter documents every screen in the shipped app: its route, the team member who owns it, what it is for, which providers and data it uses, how it is laid out, which states it can show, and the rules it enforces. Screens are grouped by journey: onboarding and authentication, customer, collector, then shared/support/admin screens. A screen reached by more than one role (Profile, Activity, Support) is described once in the group where it primarily belongs and cross-referenced from the other.

**Template used for each screen**

| Field | Meaning |
|---|---|
| **Route** | The `AppRoutes` constant or builder, with the URL pattern where parameters exist |
| **Owner** | The team member responsible for the screen; where a screen was built earlier and extended later, both are stated |
| **Source** | Files under `lib/features/` and any feature widgets |
| **Purpose** | Why the screen exists, in one or two sentences |
| **Entry** | How the user gets here |
| **Data & state** | Repository calls, providers and controllers |
| **Layout** | Top-to-bottom structure of the page |
| **States** | Loading, empty, error, success and role/status variants |
| **Rules & checks** | Validation, server calls and messages that matter for acceptance |
| **Verification** | Automated tests and screenshot evidence |

### 9.1 Screen Index and Ownership

The app has **34 distinct screens** (counting the Admin console, Dev Gallery and Placeholder as internal/tool screens) reached through **32 `GoRoute` patterns** (see Appendix A).

| # | Screen | Route | Role | Owner | Screenshots (v1.0.0) |
|---|---|---|---|---|---|
| 1 | Welcome | `/welcome` | Visitor | Sajid (Phase 4) | — (widget tests) |
| 2 | Walkthrough | `/walkthrough?role=…` | Visitor / first sign-in per role | Sajid (Phase 4) | — |
| 3 | Login | `/login` | Visitor | Sajid (Part A) | `01-login.png`, `01-login-dark.png`, `24-login-error-light.png` |
| 4 | Create account (Sign-up) | `/signup?role=…` | Visitor | Sajid (Part A) | — |
| 5 | Verify email | `/verify-email?email=…` | Visitor after sign-up / unverified login | Sajid (Phase 4 / free-plan auth) | — |
| 6 | Forgot password | `/forgot-password` | Visitor / user | Sajid (Phase 4 / free-plan auth) | — |
| 7 | Reset password | `/reset-password` | Recovering user | Sajid (Phase 4 / free-plan auth) | — |
| 8 | Pending approval | `/pending` | Pending collector | Sajid (Part A; enhanced Phase 0) | — |
| 9 | Suspended | `/suspended` | Suspended account | Sajid (Part A) | — |
| 10 | Customer shell | `/customer/*` | Active customer | Sajid (Part A foundation) | In every customer capture |
| 11 | Customer home | `/customer/home` | Active customer | Sajid (Part A) | `02-home-light.png`, `03-home-dark.png` |
| 12 | Catalogue (Rates) | `/customer/catalog` | Customer (and available to both roles via shell) | Nouman (Part B) | `04-catalog-light.png`, `04-catalog-dark.png` |
| 13 | Material detail | `/customer/catalog/:id` | Customer | Nouman (Part B) | `05-material-detail-light.png`, `05-material-detail-dark.png` |
| 14 | Estimate | `/customer/estimate` | Customer | Nouman (Part B) | `06-estimate-light.png`, `06-estimate-dark.png` |
| 15 | Request pickup | `/customer/request` | Customer | Nouman (Part B); Sajid (RPC contract) | `08-request-light.png`, `08-request-dark.png`, `08-request-200-light.png`, `08-request-200-bottom-light.png` |
| 16 | Pickups | `/customer/pickups` | Customer | Nouman (Part B) | `10-pickups-light.png`, `10-pickups-dark.png` |
| 17 | Booking detail | `/customer/pickups/:id` | Customer (owner) | Sajid (Part A) | `11-booking-detail-light.png`, `11-booking-detail-dark.png`, `11-booking-detail-weighed-light.png`, `11-booking-detail-weighed-bottom-light.png`, `23-booking-detail-completed-light.png` |
| 18 | Receipt | `/customer/pickups/:id/receipt` | Customer (owner) | Nouman (Part B) | `22-receipt-light.png`, `22-receipt-dark.png` |
| 19 | Saved addresses | `/customer/addresses` | Customer | Sajid (Phases 1–3) | — |
| 20 | Profile (shared screen) | `/customer/profile`, `/collector/profile` | Both roles | Nouman (Part B base), Hasnain (Part C collector summary), Sajid (Phase 4–5 preferences, links, alerts, deletion badge) | `12-profile-light.png`, `12-profile-dark.png`, `21-collector-profile-light.png`, `21-collector-profile-dark.png` |
| 21 | Collector shell | `/collector/*` | Active collector | Sajid (Part A foundation) | In every collector capture |
| 22 | Jobs (open pickups) | `/collector/jobs` | Active collector | Hasnain (Part C) | `13-collector-jobs-light.png`, `13-collector-jobs-dark.png` |
| 23 | Job detail | `/collector/jobs/:id` | Active collector | Hasnain (Part C) | `14-job-detail-light.png`, `14-job-detail-dark.png` |
| 24 | Active jobs | `/collector/active` | Active collector | Hasnain (Part C) | `18-active-jobs-light.png`, `18-active-jobs-dark.png` |
| 25 | Weigh pickup | `/collector/active/:id` | Assigned collector | Hasnain (Part C) | `15-weigh-accepted-*.png`, `16-weigh-input-*.png`, `17-weigh-200-*.png`, `19-weighed-*.png` |
| 26 | Earnings | `/collector/earnings` | Active collector | Hasnain (Part C) | `20-earnings-light.png`, `20-earnings-dark.png` |
| 27 | Activity & notifications | `/activity` | Both roles | Sajid (Phases 1–3) | — |
| 28 | Support | `/support` | Both roles | Sajid (Phases 1–3) | - |
| 29 | Help & FAQ | `/help` | Public and signed-in | Sajid (Phase 5) | — |
| 30 | Privacy and Terms | `/privacy`, `/terms` | Public and signed-in | Sajid (Phase 5) | — |
| 31 | Admin review | `/admin` | Allowlisted admin | Sajid (Phase 0) | — |
| 32 | Dev gallery | `/dev/gallery` | Debug only | Sajid (Part A) | — |
| 33 | Startup gate / configuration error | Startup (outside router) | System | Sajid (Part A) | — |
| 34 | Placeholder | — (unused) | — | Sajid (Part A scaffold) | — |

The screenshot numbers refer to files in `docs/screenshots/`; the complete mapping is in [Appendix E](#appendix-e---screenshot-index). Captures marked `—` belong to `v1.1.0` additions and are covered by widget tests only; see §12.11.

---

### 9.2 Onboarding and Authentication Screens

#### 9.2.1 Welcome

| Field | Detail |
|---|---|
| **Route** | `/welcome` |
| **Owner** | Sajid (Phase 4) |
| **Source** | `lib/features/onboarding/presentation/welcome_screen.dart` |
| **Purpose** | First-run entry that explains the two roles in one screen and routes a new visitor to the right sign-up form without a marketing landing page. |
| **Entry** | First launch when `settings.welcomeSeen` is false; any redirect while signed out before the flag is set; "Sign out" from Profile returns here via the router gate. |
| **Data & state** | `settingsControllerProvider` (welcome flag), `authSessionProvider` / `authControllerProvider` for the signed-in listener, `context.go`. Completing onboarding marks `welcomeSeen` and a per-role `walkthroughSeen`. |
| **Layout** | `PaperScaffold` with the `BrandMark` logo emblem (120 dp), the Fraunces wordmark **SmartKabari** and the tagline "Turn your waste into value", followed by an editorial paragraph. Two role cards: **I have scrap to sell** (kicker `FOR HOUSEHOLDS & SHOPS`, CTA "Continue as customer" → `/signup?role=customer`) and **I collect scrap** (kicker `FOR KABARIWALAS`, CTA "Continue as kabariwala" → `/signup?role=collector`). Below: "How it works" (walkthrough), "I already have an account" (login), and small links to Help & FAQ, Privacy and Terms. |
| **States** | Static; no async state. Buttons are disabled while navigating. |
| **Rules & checks** | Welcome is only shown while signed out or during onboarding; the redirect gate sends a signed-in user straight to their role home. Help, Privacy and Terms remain reachable for signed-out visitors. |
| **Verification** | `test/features/onboarding/onboarding_test.dart`. |

#### 9.2.2 Walkthrough

| Field | Detail |
|---|---|
| **Route** | `/walkthrough` (no role) or `/walkthrough?role=customer` / `?role=collector` |
| **Owner** | Sajid (Phase 4) |
| **Source** | `lib/features/onboarding/presentation/walkthrough_screen.dart` |
| **Purpose** | Teaches the loop in four steps per role and is shown once automatically after a user first reaches their role shell. |
| **Entry** | "How it works" on Welcome; auto-redirect after sign-in for the first time in that role; "Skip" or "Get started" completes it. |
| **Data & state** | `role` query parameter parsed to `UserRole`; `settingsControllerProvider` marks the walkthrough seen for that role (`walkthroughSeenFor(isCollector)`); CTA navigates to `/signup?role=…` when signed out or to the role home when signed in. |
| **Layout** | Kicker `HOW IT WORKS · CUSTOMER` or `HOW IT WORKS · KABARIWALA`; title "SmartKabari in four steps" (customer) / collector variant; step counter "Step N of 4"; a large `STEP 0N` numeral; title and body; footer with "Skip" and "Next" / "Get started". |
| **Content** | **Customer:** *See today's rates* · *Book a two-hour window* (copy describes the pickup window loosely; the actual picker offers three 3-hour windows) · *Weighed honestly* · *Confirm & get paid in cash*. **Collector:** *Find open pickups nearby* · *Accept in one tap* · *Record actual weights* · *Get confirmed & track earnings*. |
| **States** | Page index 0–3; last step shows "Get started". Reduced motion respected via `motionDuration`. |
| **Rules & checks** | Signed-out visitors can preview either role without side effects. Signed-in users cannot re-enter the walkthrough once it is marked seen — the router redirects to the role home. |
| **Verification** | `test/features/onboarding/onboarding_test.dart`; walkthrough redirect matrix in `test/core/routing_test.dart`. |

#### 9.2.3 Login

| Field | Detail |
|---|---|
| **Route** | `/login` |
| **Owner** | Sajid (Part A foundation) |
| **Source** | `lib/features/auth/presentation/login_screen.dart`, shared `auth_widgets.dart` |
| **Purpose** | Email and password sign-in with mapped, specific feedback and routing into the right account state. |
| **Entry** | Welcome → "I already have an account"; signed-out redirect from any protected route; after sign-out. |
| **Data & state** | `authControllerProvider` (`signIn(email, password)`); `authSessionProvider`. Errors come back as `AppFailure` from `mapAuthError`. |
| **Layout** | Brand block (`SmartKabari`, "Scrap pickup, weighed honestly."), mono kicker, Fraunces heading, `AppTextField` Email and Password (with show/hide toggle labelled "Show password" / "Hide password"), inline error banner, `PrimaryButton` "Sign in" (loading state while pending), text link "Forgot password?", secondary link "Create an account". |
| **States** | Idle, submitting (button spinner, fields disabled), field validation errors, mapped auth error banner, `email_not_confirmed` handled specially. |
| **Rules & checks** | Email and password are required; empty password shows "Enter your password." On `email_not_confirmed` the screen navigates to `/verify-email?email=<email>` instead of only showing an error. `invalid_credentials` → "Email or password is incorrect." `over_email_send_rate_limit` / `over_request_rate_limit` / `rate_limit_exceeded` → "Too many attempts. Wait a minute, then try again." (retryable). Rate-limit and network messages are covered by `login_error_feedback_test.dart`. |
| **Verification** | `test/features/auth/login_error_feedback_test.dart`, `auth_screens_test.dart`, `auth_controller_test.dart`, `auth_error_mapper_test.dart`. Screenshots `01-login.png`, `01-login-dark.png`, `24-login-error-light.png`. |

#### 9.2.4 Create Account (Sign-up)

| Field | Detail |
|---|---|
| **Route** | `/signup` or `/signup?role=customer` / `?role=collector` |
| **Owner** | Sajid (Part A foundation) |
| **Source** | `lib/features/auth/presentation/signup_screen.dart` |
| **Purpose** | Creates a Supabase Auth account with profile metadata and the chosen role. |
| **Entry** | Welcome role cards, walkthrough CTA, Login → "Create an account". |
| **Data & state** | `authControllerProvider.signUp(...)` passes `full_name`, `phone`, `role` in user metadata and `emailRedirectTo: AuthConfig.emailRedirectTo` (`smartkabari://auth-callback`). |
| **Layout** | Heading "Create an account"; fields Full name, Mobile number (hint `03XX XXXXXXX or +92 3XX XXXXXXX`), Email, Password ("At least 8 characters." + show/hide); role selector "I am a" with two segments `CUSTOMER` / `KABARIWALA` prefilled from the query parameter; an `InfoNote` explaining the collector path ("First verify your email using the link we send you, then an admin reviews your Kabariwala account before you can accept pickups." — code-mode copy mentions a 6-digit code); `PrimaryButton` "Create account"; link "I already have an account". |
| **States** | Idle, submitting, field errors, mapped auth error, success → `/verify-email?email=…`. |
| **Rules & checks** | Full name 2–80 characters; phone matches `^(\+92\|0)3[0-9]{9}$`; email shape; password ≥ 8. Server-side `handle_new_user` re-validates name (`NAME_REQUIRED`) and phone (`PHONE_INVALID`) and forces collectors to `account_status = pending`. `user_already_exists` maps to "An account with this email already exists." |
| **Verification** | `test/features/auth/auth_screens_test.dart`, `test/core/validators_test.dart`. No device screenshot yet. |

#### 9.2.5 Verify Email

| Field | Detail |
|---|---|
| **Route** | `/verify-email?email=<encoded email>` |
| **Owner** | Sajid (Phase 4, reworked for free-plan link-first auth in `07b7925`) |
| **Source** | `lib/features/auth/presentation/verify_email_screen.dart`, `auth_widgets.dart` |
| **Purpose** | Check-inbox screen after sign-up, or after a sign-in attempt with an unconfirmed email. |
| **Entry** | Successful sign-up; Login handling of `email_not_confirmed`. Signed-in users are redirected away by the router. |
| **Data & state** | Email from the query parameter; `AuthRepository.resendVerification(email)` and a re-check of the current session/profile; a 60-second resend cooldown timer owned by the screen. |
| **Layout** | Editorial header "Check your inbox"; explanation that the confirmation link must be opened on the same phone ("Open it on this phone…"); the email address displayed in mono; `PrimaryButton` "Resend email" with countdown, `SecondaryButton` "I've opened the link" (re-checks the session); explanatory note when the email has not arrived; link back to sign-in. When `AuthConfig.emailOtpEnabled` is true, the screen additionally shows a 6-digit code field, "Verify email" and resend. |
| **States** | Waiting, resending, cooldown (button disabled with remaining seconds), "still not verified" guidance, error banner, success → router sends the verified user to their role home or `/pending`. |
| **Rules & checks** | Link-first is the default on the Free plan because templates are locked to `{{ .ConfirmationURL }}`. Resending is throttled locally for 60 s; Supabase's own limits map to "Too many attempts. Wait a minute, then try again." `otp_expired`/`invalid_otp` in link mode tell the user the link expired and offer a resend. |
| **Verification** | `test/features/auth/auth_screens_test.dart`, `auth_error_mapper_test.dart`; live check-inbox flow documented in README. |

#### 9.2.6 Forgot Password

| Field | Detail |
|---|---|
| **Route** | `/forgot-password` |
| **Owner** | Sajid (Phase 4, reworked for link-first auth) |
| **Source** | `lib/features/auth/presentation/forgot_password_screen.dart` |
| **Purpose** | Starts password recovery by email. |
| **Entry** | Login → "Forgot password?". |
| **Data & state** | `authControllerProvider.sendPasswordReset(email)` → `resetPasswordForEmail(email, redirectTo: AuthConfig.emailRedirectTo)`. In code mode also `verifyRecoveryOtp(email, code)`. |
| **Layout** | Header "Reset your password"; email field; in default link mode: "Send reset link" → confirmation state with "Check your inbox", "We sent a password reset link to <email>. Open it on this phone to choose a new password.", "Open the link in the email on this phone…", "Resend email" and "Use a different email"; "Back to sign in". In code mode: "Send reset code", 6-digit code field (`^\d{6}$`), "Verify code". |
| **States** | Entry, sent confirmation, resend cooldown, mapped errors (`user_not_found`, `over_email_send_rate_limit`), success → recovery flow. |
| **Rules & checks** | Email must be valid. The recovery link opens `smartkabari://auth-callback`, exchanged by PKCE; `RecoveryAwarePkceStorage` detects the `/passwordRecovery` verifier suffix so the app opens `/reset-password` even on a cold start. |
| **Verification** | `test/features/auth/auth_screens_test.dart`, `test/core/recovery_pkce_storage_test.dart`. |

#### 9.2.7 Reset Password

| Field | Detail |
|---|---|
| **Route** | `/reset-password` |
| **Owner** | Sajid (Phase 4, reworked for link-first auth) |
| **Source** | `lib/features/auth/presentation/reset_password_screen.dart` |
| **Purpose** | Lets a user who followed a recovery link choose a new password. |
| **Entry** | Recovery link deep link (warm or cold start) or code verification. While `passwordRecoveryActiveProvider` is true the router permits only this route. |
| **Data & state** | `authControllerProvider.updatePassword(password)`; `passwordRecoveryActiveProvider` cleared on success or cancel. |
| **Layout** | Heading "Choose a new password"; helper "Use at least 8 characters. You will stay signed in after saving."; New password and Confirm new password fields with show/hide; `PrimaryButton` "Save new password"; text action "Cancel and sign out". |
| **States** | Entry, submitting, validation errors ("Use at least 8 characters.", "Passwords do not match."), mapped errors (`same_password`, `weak_password`, expired session), success snackbar "Password updated. You are signed in." then normal routing. |
| **Rules & checks** | Password ≥ 8 and both fields equal. On success the user stays signed in and the recovery flag clears. "Cancel and sign out" clears the flag and signs out to `/login`. |
| **Verification** | `test/features/auth/auth_screens_test.dart`, `test/core/recovery_pkce_storage_test.dart`, `test/core/routing_test.dart` (recovery redirects). |

#### 9.2.8 Pending Approval

| Field | Detail |
|---|---|
| **Route** | `/pending` |
| **Owner** | Sajid (Part A; enhanced in Phase 0 with verification banner, review status and Realtime) |
| **Source** | `lib/features/auth/presentation/pending_approval_screen.dart` |
| **Purpose** | Holds a collector whose account is not yet approved, explains what is happening, and flips to the collector shell automatically when an admin approves. |
| **Entry** | Sign-in or session restore for a collector with `account_status = pending`; router allows only this route for pending profiles. |
| **Data & state** | `currentProfileProvider`; `myProfileStreamProvider` (Realtime stream of the caller's `profiles` row); `authControllerProvider.refresh()`. Pull-to-refresh, app-resume listener, the "Refresh status" button and the Realtime stream all trigger a refresh. |
| **Layout** | Fraunces heading "Almost there, <first name>."; body "Your Kabariwala account needs a quick review before you can accept pickups."; a verified card "Email verified — Your email is confirmed. Signing in on another device will work."; `REVIEW STATUS` section with "Kabariwala approval — An admin checks your name and area before activating the account."; optional `Note: <status_reason>`; explanatory line "This screen updates automatically when an admin approves you. You can also pull down, tap Refresh status, or reopen the app."; "Signed in as <email>"; "Last checked HH:mm"; `PrimaryButton` "Refresh status"; "Sign out". |
| **States** | Pending (normal), refreshing, error refreshing (previous content stays), approved → router redirects to `/collector/jobs`. |
| **Rules & checks** | A pending collector cannot reach any other route. If an admin rejects or suspends the account (`pending → suspended`), the profile status changes and the router sends the user to `/suspended` with the reason. |
| **Verification** | `test/features/auth/auth_screens_test.dart`, `test/core/routing_test.dart`, `test/features/auth/session_isolation_test.dart`. No device screenshot yet. |

#### 9.2.9 Suspended

| Field | Detail |
|---|---|
| **Route** | `/suspended` |
| **Owner** | Sajid (Part A; reason display Phase 0) |
| **Source** | `lib/features/auth/presentation/suspended_screen.dart` |
| **Purpose** | Blocks a suspended account and shows the admin's reason. |
| **Entry** | Sign-in or session restore for a profile with `account_status = suspended`; also when an active collector is suspended while using the app. |
| **Data & state** | `currentProfileProvider` (`statusReason`); `authControllerProvider.signOut()`. |
| **Layout** | Header "Your account is suspended."; explanation "Contact the SmartKabari team if you think this is a mistake."; a `REASON` block showing `status_reason` when present; `PrimaryButton` "Sign out". |
| **States** | Normal, signing out, error signing out. |
| **Rules & checks** | The router allows only `/suspended` for suspended profiles. There is no self-reactivation; an admin must reactivate the account. |
| **Verification** | `test/features/auth/auth_screens_test.dart`, `test/core/routing_test.dart`. |

#### 9.2.10 Startup Gate and Configuration Error

| Field | Detail |
|---|---|
| **Route** | None — rendered outside the router while the initial session/profile loads or when configuration is missing |
| **Owner** | Sajid (Part A) |
| **Source** | `lib/features/auth/presentation/startup_gate.dart`, `lib/main.dart` (`ConfigurationErrorApp`), `lib/app.dart` |
| **Purpose** | Prevents a flash of the login screen during startup and shows a retryable error if the session/profile cannot load; shows setup instructions when Supabase configuration is absent. |
| **Entry** | App launch. |
| **Data & state** | `authControllerProvider` initial `AsyncLoading`; `Env.isConfigured`. |
| **Layout** | `StartupGate`: paper background, `SmartKabari` wordmark and "Scrap pickup, weighed honestly." with a static loading indicator. If loading fails: `PaperScaffold` with `ErrorState` and Retry calling `authControllerProvider.notifier.refresh()`. `ConfigurationErrorApp`: explains that `config/dev.json` is missing and how to pass `--dart-define-from-file`. |
| **Rules & checks** | The gate is shown only when there is no value and no error yet (`auth.isLoading && !auth.hasValue && !auth.hasError`); later loading states (sign-in, refresh) keep the current screen mounted so typed input and mapped errors survive. |
| **Verification** | `test/features/auth/auth_controller_test.dart`, `test/features/auth/auth_screens_test.dart`. |

---

### 9.3 Customer Screens

#### 9.3.1 Customer Shell

| Field | Detail |
|---|---|
| **Route** | `/customer` branch of `StatefulShellRoute.indexedStack` |
| **Owner** | Sajid (Part A foundation) |
| **Source** | `lib/features/shell/presentation/customer_shell.dart` |
| **Purpose** | Persistent four-tab container for the customer journey that keeps each tab's navigation stack. |
| **Entry** | Sign-in / restore for an active customer; `profile.homeRoute` for customers. |
| **Data & state** | `StatefulNavigationShell`; unread count via `notificationsControllerProvider` for the bell. |
| **Layout** | Indexed stack of branch navigators with the custom `LedgerTabBar` at the bottom: **Home** (`Icons.home_outlined`), **Rates** (`Icons.sell_outlined`), **Pickups** (`Icons.receipt_long_outlined`), **Profile** (`Icons.person_outline`). The bar has a kraft base, ochre active underline, ≥48 dp targets and text labels. |
| **States** | Active tab tracking; tab state preserved when switching. |
| **Rules & checks** | Bottom navigation appears only on the tab roots and in-shell children. Focused flows (estimate, request, booking detail, receipt, saved addresses, activity, support) are pushed on top of the shell as full-screen pages. |
| **Verification** | Router tests (`test/core/app_router_test.dart`, `test/core/routing_test.dart`); visible in all customer screenshots. |

#### 9.3.2 Customer Home

| Field | Detail |
|---|---|
| **Route** | `/customer/home` |
| **Owner** | Sajid (Part A) |
| **Source** | `lib/features/home/presentation/customer_home_screen.dart`, `home/application/home_controller.dart` |
| **Purpose** | Dashboard answering three questions at a glance: is there an active pickup, what is my scrap worth today, and what can I do next. |
| **Entry** | First customer tab; post-login role home; tapping a notification that maps to home. |
| **Data & state** | `homeControllerProvider` combines the current profile, the active pickup (latest non-terminal booking with items), the recent completed booking with a receipt, and the catalogue view; `notificationBell` unread count. Refresh on pull-to-refresh, resume and reconnect. |
| **Layout** | Header: moss kicker `ISLAMABAD · SCRAP LEDGER`, greeting **Assalam-o-Alaikum, <first name>** (`h2`), notification bell and a 48 dp `ProfileAvatar` (signed URL when the profile has a picture, otherwise initials) that opens Profile. **"What’s your scrap worth?"** `AppCard` with caption "Live rates for Islamabad" or "Rates updated <relativePriceAge>" and `PrimaryButton` "Estimate value". **QUICK ACTIONS / What do you need?** `SectionHeader` over a 2×3 `ActionGrid` of six equal tiles: Book a pickup, Rates, Pickups (active-count badge), Saved addresses, Activity, Support. **TODAY'S RATES / Live scrap rates** `SectionHeader` with "See all" → Rates, then up to six curated price rows from `curatedPriceStrip`, and the trust line "Server-calculated totals · Cash on pickup · Admin-approved kabariwalas". **ACTIVE PICKUP**: "In progress" or "Nothing scheduled" with the active booking card and "Track pickup" CTA. **RECENT / Latest pickups**: the latest completed pickup and "View receipt" when present. |
| **States** | Loading skeletons (`SkeletonCard`); error states for pickups and rates with Retry; empty active state ("No active pickup. Estimate your scrap to get started."); no prices ("No reference prices are available yet."); no receipt yet (card omitted). |
| **Rules & checks** | Home is read-only; it never computes totals — it displays `estimatedTotalPaisa`, `finalTotalPaisa` and status labels returned by the server. It uses `PaperScaffold`, `SectionHeader`, `LedgerRow`, `StampChip`, `MoneyText` and feature cards only. |
| **Verification** | `test/features/home/home_screen_test.dart`. Screenshots `02-home-light.png`, `03-home-dark.png`. |

#### 9.3.3 Catalogue (Rates)

| Field | Detail |
|---|---|
| **Route** | `/customer/catalog` |
| **Owner** | Nouman (Part B) |
| **Source** | `lib/features/catalog/presentation/catalog_screen.dart`, `catalog/application/catalog_controller.dart`, widgets `MaterialRow`, `CategoryChips`, shared `widgets/category_meta.dart` |
| **Purpose** | Shows every active material with its current admin-published reference price per kg, with search, category filters and sorting. |
| **Entry** | Customer shell tab **Rates**; Home → "See all". |
| **Data & state** | `catalogControllerProvider` reads `material_current_prices` via `CatalogRepository.watchMaterials()` (Realtime refresh) with pull-to-refresh fallback; local UI state for search text, category and sort option. |
| **Layout** | `PageHeader` with kicker `CATALOGUE`, title **Scrap rates** and a mono line "Price list refreshed <relative age>" derived from the latest `updatedAt`. Search field (semantic label "Search"), a Sort action (tooltip "Sort by"; Listed order, Name A–Z, Price high to low, Recently updated) and horizontal `CategoryChips` built from the 10 categories (All, Paper, Plastic, Metal, Glass, E-waste, Textile, Rubber, Battery, Organic, Construction). When a category is selected, a `StatusBanner` shows that category's safety note (for example battery handling). Without a category the list is grouped by category with section headers; with a category, search or sort it is a flat `ListView.builder` of `MaterialRow`: name, category/description snippet and `PriceTag` (`Rs 30/kg`). Tapping opens `/customer/catalog/<id>`. |
| **States** | Loading skeleton list; error state "We could not load the reference prices." with Retry; empty catalogue "No materials listed yet"; filtered-empty "Nothing matches "<query>"" with "Clear search" or "No <category> materials listed" with "Show all". |
| **Rules & checks** | Only active materials are shown (view filter). Filtering is case-insensitive over name, slug and category; sort is client-side. Prices are always labelled as reference rates. |
| **Verification** | `test/features/catalog/catalog_controller_test.dart`, `catalog_screen_test.dart`. Screenshots `04-catalog-light.png`, `04-catalog-dark.png`. |

#### 9.3.4 Material Detail

| Field | Detail |
|---|---|
| **Route** | `/customer/catalog/:id` |
| **Owner** | Nouman (Part B) |
| **Source** | `lib/features/catalog/presentation/material_detail_screen.dart` |
| **Purpose** | Explains one material: what is accepted, what is not, how the rate is applied, and worked price examples, then starts an estimate with it. |
| **Entry** | Tap a row in Catalogue; "Estimate with this" from elsewhere. |
| **Data & state** | Reads the catalogue provider and finds the material by id; no separate network call. Estimate hand-off passes the material via `state.extra` and the estimate draft. |
| **Layout** | Kicker `MATERIAL`, Fraunces material name, category chip (one of the 10 categories), "Reference price · updated <age>", hero price in mono (`Rs 320/kg`), description, **Accepted / Not accepted** guidance lists (material-specific copy for the original eight materials, with category-level guidance for the new categories and safety notes for batteries and organic materials), `PRICE EXAMPLE` card (`1 kg = Rs …`, `10 kg = Rs …`, with the note "Example only — final amount uses the weight recorded at pickup."), `InfoNote` "Final price is based on the weight recorded at pickup. This is a reference rate.", `PrimaryButton` "Estimate with this" and secondary "Add to estimate". |
| **States** | Loading skeleton; not found ("This material is no longer listed." with Back); error with Retry; loaded. |
| **Rules & checks** | The 10 kg example is computed with `Pricing.lineTotalPaisa(10000, price)` so it uses the same rounding rule as the server. Nothing is written to the database from this screen. |
| **Verification** | `test/features/catalog/material_detail_test.dart`. Screenshots `05-material-detail-light.png`, `05-material-detail-dark.png`. |

#### 9.3.5 Estimate

| Field | Detail |
|---|---|
| **Route** | `/customer/estimate` |
| **Owner** | Nouman (Part B) |
| **Source** | `lib/features/estimate/presentation/estimate_screen.dart`, `estimate/application/estimate_controller.dart`, widgets `EstimateLineTile`, `MaterialPickerSheet`; draft persistence via `EstimateDraftStore` |
| **Purpose** | Local calculator that shows what a load is worth at today's reference rates before the customer commits to a booking. |
| **Entry** | Home → "Estimate value" / "Quick actions"; Catalogue → Material detail → "Estimate with this"; "Estimate value" button on Pickups empty state. |
| **Data & state** | `estimateControllerProvider` holds `(materialId, kg)` lines; `catalogControllerProvider` supplies current prices; `estimateDraftStoreProvider` persists the draft locally and `initialEstimateDraftProvider` restores it on launch; `Pricing.lineTotalPaisa` computes line totals locally. |
| **Layout** | Kicker `ESTIMATE`, title **Build your estimate**, subtitle "Add the materials you want to sell."; list of `EstimateLineTile`s (material name, `KgField` weight, mono line total, remove button with semantic label "Remove <name>"); "Add material" opens `MaterialPickerSheet` (bottom sheet listing active materials, excludes ones already added, enforces the 8-material cap); summary block with **Estimated value** in `moneyXl`; `InfoNote`: "Estimate only — the final amount is calculated by the server after weighing and cannot be paid out from this screen."; `PrimaryButton` "Continue to request" (disabled when no lines). |
| **States** | Loading materials; error loading materials with Retry; empty estimate (no lines, disabled CTA); lines added; cap message "You can add up to 8 materials."; invalid weight inline; restored draft. |
| **Rules & checks** | 1–8 materials, each 0.1–500 kg (100–500,000 g) entered in kg with up to 3 decimals and converted with `(kg × 1000).round()`. Draft changes are stored on the device; clearing is explicit. Continuing passes the lines to Request pickup through `state.extra` and keeps the draft. |
| **Verification** | `test/features/estimate/estimate_screen_test.dart`, `test/core/formatting_test.dart` (pricing). Screenshots `06-estimate-light.png`, `06-estimate-dark.png`. |

#### 9.3.6 Request Pickup

| Field | Detail |
|---|---|
| **Route** | `/customer/request` |
| **Owner** | Nouman (Part B UI); server contract by Sajid (`create_booking`) |
| **Source** | `lib/features/request/presentation/request_screen.dart`, `request/application/request_form_controller.dart`, `summary_block.dart` |
| **Purpose** | Collects address, area, date, time window, notes and material weights, then submits one `create_booking` call. |
| **Entry** | Estimate → "Continue to request"; Home → "Book a pickup"; Receipt → "Book again" (prefills items). |
| **Data & state** | `requestFormControllerProvider` holds form fields and the item lines; reads saved addresses (`savedAddressesControllerProvider`) and the catalogue for current prices; submits `CreateBookingInput` to `customerBookingRepositoryProvider.createBooking(...)`; on success navigates to `/customer/pickups/<id>?created=1`. |
| **Layout** | `PageHeader` with title **Request pickup**. `PICKUP` section: optional "Saved addresses" chips ("Use <label>: <address>") that fill address and area; Address (multi-line), Area (`AreaDropdown` / `showAreaPicker`: searchable list of 271 areas in six groups plus typed "Other", 2–64 characters), City (read-only "Islamabad"). `MATERIALS` section: list of item lines with material name, `KgField` weight, line estimate and remove; "Add material" (`MaterialPickerSheet`, max 8). `Date` and `Pickup window` via `SlotPicker` (today to +14 days; Morning 9 am–12 pm, Afternoon 12–3 pm, Evening 3–6 pm). `NOTES` section: optional notes (≤ 300). `SummaryBlock` with estimated total (labelled estimate) and the "Price subject to actual weight" note. `PrimaryButton` "Send request". |
| **States** | Loading rates skeleton; rates error banner with "Try again"; empty items; per-field validation errors; submitting; mapped server errors; success navigation. |
| **Rules & checks** | Address 10–160 characters after trimming; area chosen from the picker or typed as "Other" (2–64 characters after trimming; empty shows "Choose your area."); date is a calendar date from today to +14 days (`INVALID_DATE`); slot one of three (`INVALID_SLOT`); 1–8 unique materials, 100–500,000 g each (`INVALID_QUANTITY`); notes ≤ 300. The client never sends a total or price. Server errors map to focused guidance: `PRICE_MISSING` shows "Refresh rates and try again" and a rate-refresh action; `INVALID_DATE`/`INVALID_SLOT` focus the picker; `INVALID_QUANTITY` focuses the first invalid weight. Double-tap is blocked while submitting. Date picker labels are never converted through UTC. |
| **Verification** | `test/features/request/request_screen_test.dart`; date/slot rules in `test/core/validators_test.dart` and `test/core/formatting_test.dart`. Screenshots `08-request-light.png`, `08-request-dark.png`, plus 200% text-scale captures `08-request-200-light.png` (top) and `08-request-200-bottom-light.png` (CTA). |

#### 9.3.7 Pickups

| Field | Detail |
|---|---|
| **Route** | `/customer/pickups` |
| **Owner** | Nouman (Part B) |
| **Source** | `lib/features/pickups/presentation/pickups_screen.dart`, `pickups/application/pickups_controller.dart`, `widgets/pickup_card.dart` |
| **Purpose** | The customer's pickup ledger: every booking the customer has made, split into active and completed, with slip search and the next pickup summary. |
| **Entry** | Customer shell tab **Pickups**; Home → "Pickups" / "Track pickup"; after creating a booking. |
| **Data & state** | `pickupsControllerProvider` reads the customer's bookings with embedded items and counterpart, newest first, refreshed by pull-to-refresh, resume, reconnect and the booking Realtime stream; local state for segment (Active / Completed) and search query. |
| **Layout** | Kicker `PICKUP LEDGER`, title **Pickups**; search field "Search by slip number"; `SegmentedControl` **Active** / **Completed**; optional next-pickup line "Next pickup: <date, slot> · <status>. <next step>"; list of `PickupCard`s showing slip number, status `StampChip`, area, item count, estimated or final total, pickup date/slot and a chevron to `/customer/pickups/<id>`. |
| **States** | Loading skeletons; error "We could not load your pickups." with Retry; empty active "No pickups yet — Estimate your scrap to get started." with "Estimate value"; empty completed "Nothing completed yet — Confirmed pickups and receipts will appear here."; search-empty "No pickups match "<query>"" with "Clear search"; pull-to-refresh. |
| **Rules & checks** | Active contains `requested`, `accepted`, `in_progress`, `weighed`; Completed contains `completed` and `cancelled`. Search is a case-insensitive substring match on `slip_no`. Totals come from server fields only. |
| **Verification** | `test/features/pickups/pickups_screen_test.dart`. Screenshots `10-pickups-light.png`, `10-pickups-dark.png`. |

#### 9.3.8 Booking Detail

| Field | Detail |
|---|---|
| **Route** | `/customer/pickups/:id` (optional `?created=1`) |
| **Owner** | Sajid (Part A) |
| **Source** | `lib/features/booking/presentation/booking_detail_screen.dart`, `booking/application/booking_detail_providers.dart`, `widgets/item_ledger.dart` |
| **Purpose** | Customer-side command centre for one pickup: live status, timeline, counterpart contact, item weights and totals, and the actions allowed in the current state (cancel, confirm cash, view receipt, report an issue). |
| **Entry** | Pickups → tap a card; Home → "Track pickup"; after creating a booking (`?created=1` shows the success banner); notification taps. |
| **Data & state** | `bookingDetailProvider(id)` streams the booking row via Realtime and returns the full booking with items, material names and counterpart profile; `bookingActionControllerProvider` performs `cancelBooking(id)` and `confirmBooking(id)` and invalidates the pickups/detail/home providers. |
| **Layout** | Kicker `BOOKING`, slip number in mono with a copy action ("Slip number copied."), status `StampChip`, `BookingTimeline` (six steps: Requested → Accepted → In progress → Weighed → Completed, with Cancelled terminal), pickup details card (date and slot, address, area, city, notes when present), `ItemLedger` (estimated vs actual kg; unit price and line total once weighed; estimated total or **Final (server-calculated)** total), "Your kabariwala" card once assigned (Name, Assigned date, Phone, **Call** and **WhatsApp** actions with prefilled greeting "Assalam-o-Alaikum, regarding my pickup <slip>."), action area by state. |
| **States** | Loading skeleton; error "We could not load this pickup." with Retry (non-retryable when not participant); `?created=1` success banner "Pickup request sent — Track your pickup below. We will update this page as the kabariwala accepts and weighs your scrap."; status variants: `requested`/`accepted` → "Cancel pickup"; `weighed` → emphasis card with the final total and `PrimaryButton` "Confirm & record cash payment"; `completed` → "View receipt"; `cancelled` → read-only summary. |
| **Rules & checks** | **Cancel:** dialog "Cancel this pickup? — The kabariwala will no longer see this request." → `cancel_booking`; allowed only in `requested` or `accepted`; success snackbar "Pickup cancelled." **Confirm:** confirmation dialog "Confirm that you received Rs <total> in cash from <recipient>. This closes the pickup and unlocks your receipt." → `confirm_booking`; allowed only in `weighed`; success "Pickup confirmed." and the receipt action appears. "Report an issue with this pickup" navigates to Support with the pickup category and slip context. `INVALID_STATE` shows "This pickup has already moved on. Refresh to see the latest status." Actions are disabled while pending and invalidated on success so Home and Pickups update immediately. |
| **Verification** | `test/features/booking/booking_action_controller_test.dart`, `booking_detail_screen_test.dart`. Screenshots `11-booking-detail-light.png`, `11-booking-detail-dark.png` (requested/assigned), `11-booking-detail-weighed-light.png` and `11-booking-detail-weighed-bottom-light.png` (weighed, confirm card), `23-booking-detail-completed-light.png` (completed with receipt), plus TalkBack focus captures `25-talkback-detail-*.png` and `25-talkback-detail-status.png`. |

#### 9.3.9 Receipt

| Field | Detail |
|---|---|
| **Route** | `/customer/pickups/:id/receipt` |
| **Owner** | Nouman (Part B) |
| **Source** | `lib/features/pickups/presentation/receipt_screen.dart` |
| **Purpose** | Permanent proof of the completed cash pickup, written as a numbered receipt that can be copied or shared as text. |
| **Entry** | Booking detail (completed) → "View receipt"; Home → "View receipt" on the recent receipt card; Pickups → Completed → card → booking → receipt; notification "Pickup completed". |
| **Data & state** | Loads the booking and its single transaction through the customer booking repository (`getReceipt(bookingId)`); read-only. |
| **Layout** | Kicker `RECEIPT`, Fraunces title, `ReceiptCard` built on `WeighSlipCard`: SmartKabari header, **Receipt** number `SKR-YYMMDD-####` in mono, **Slip** number, **Amount** in `moneyXl`, **Method: CASH**, **Paid on** date, **Pickup** date and window, **Address**, item list (`- <material>: <kg> kg — Rs <line total>`), double rule, note "Final amount was calculated by the server after weighing." and "Price locked at booking. Payment was cash on pickup." Actions: `PrimaryButton` "Share or save as text" (copies a plain-text receipt to the clipboard and shows "Receipt copied as text. Paste it to save or share."), secondary "Copy receipt number" ("Receipt number copied."), "Book again" (opens Estimate prefilled with these items), "Done". |
| **States** | Loading; not yet available ("Receipt not available yet — This receipt appears here after the pickup is completed and cash payment is confirmed."); error "We could not load this receipt." with Retry; loaded. |
| **Rules & checks** | The client never generates receipt numbers or amounts; both come from `transactions`. Sharing is clipboard text (no external share intent plugin is bundled). "Book again" reuses the booked material ids and actual/estimated weights as a draft. |
| **Verification** | `test/features/pickups/receipt_screen_test.dart` (in the `pickups` test folder). Screenshots `22-receipt-light.png`, `22-receipt-dark.png`. |

#### 9.3.10 Saved Addresses

| Field | Detail |
|---|---|
| **Route** | `/customer/addresses` |
| **Owner** | Sajid (Phases 1–3) |
| **Source** | `lib/features/addresses/presentation/saved_addresses_screen.dart`, `addresses/application/saved_addresses_controller.dart` |
| **Purpose** | Lets a customer store labelled pickup addresses (home, shop) once and reuse them while requesting a pickup. |
| **Entry** | Home → "Saved addresses"; Profile → "Saved addresses"; Request pickup → "Saved addresses" (optional selector). |
| **Data & state** | `savedAddressesControllerProvider` lists the customer's own rows (RLS) and calls `save_saved_address(label, addressLine, area, city, addressId?)` and `delete_saved_address(id)`; no direct table writes. |
| **Layout** | Title **Saved addresses**; `ADDRESSES` list where each card shows the label in Fraunces, the street address, "`<area> · <city>`" in mono, an edit icon (`Edit <label>`) and a delete icon (`Delete <label>`); `PrimaryButton` "Add address". The add/edit form is a `showLedgerSheet` bottom sheet with fields Label (hint "For example Home or Shop"), Address, Area (`AreaDropdown` / `showAreaPicker`, 271 areas or typed "Other"), City (read-only "Islamabad"), and buttons "Save address" / "Update address" and "Cancel". |
| **States** | Loading; error with Retry; empty "No saved addresses — Save your home or shop address once and reuse it when booking a pickup."; loaded; saving; delete confirmation dialog "Delete this address? — Saved address "<label>" will be removed." with Cancel / Delete. |
| **Rules & checks** | Label 1–40 characters, unique per customer (`DUPLICATE_LABEL` → "You already have a saved address with that label."); address 10–160; area from the picker or typed "Other", 2–64 characters (`Validators.area`, enforced again by `save_saved_address` in `0016`); city "Islamabad". Maximum 10 addresses (`ADDRESS_LIMIT` → "You can save up to 10 addresses."). Only customers can use these RPCs (`FORBIDDEN` for other roles). Success snackbars: "Address saved.", "Address updated.", "Address deleted." |
| **Verification** | `test/features/addresses/saved_addresses_test.dart`; RPC rules in migration `0013`. No device screenshot yet (§12.11). |

#### 9.3.11 Profile — Customer Mode

The profile screen is shared by both roles and is described once here; the collector-specific sections are in §9.4.7. Customer mode shows the avatar and identity block, the personal-details and account-status cards, and the preference, alert and link tiles; it does not show collector statistics and has no `PageHeader` (the avatar and name lead the page).

| Field | Detail |
|---|---|
| **Route** | `/customer/profile` (and `/collector/profile`) |
| **Owner** | Nouman (Part B base + edit form); Hasnain (Part C collector summary); Sajid (Phase 4–5 theme, alerts, Activity tile, support/legal links, deletion badge; post-`v1.1.0` profile pictures) |
| **Source** | `lib/features/profile/presentation/profile_screen.dart`, `profile/application/profile_edit_controller.dart`, `profile/application/avatar_controller.dart`, `settings/application/settings_controller.dart`, `admin/presentation/admin_entry_button.dart` |
| **Purpose** | Lets the user set a profile picture, view and edit name, phone, area and city; change appearance and alert preferences; open Activity and saved addresses; and reach support, help, legal pages and (for allowlisted admins) the Admin Review console. |
| **Entry** | Shell tab **Profile**; Home monogram button. |
| **Data & state** | `currentProfileProvider`; `profileEditControllerProvider` calls `update_my_profile`; `avatarControllerProvider` (with `avatarPickerProvider` and `avatarUrlProvider(path)`) picks or captures, compresses to at most 1024 px, checks the 2 MB limit, uploads to the `avatars` bucket, calls `set_my_avatar` and refreshes the profile; `settingsControllerProvider` persists theme and alert switches locally; `notificationsControllerProvider` supplies the unread count; `adminStatusProvider` decides whether the admin entry shows; `authControllerProvider.signOut()`. |
| **Layout** | Top block: centred 96 dp `ProfileAvatar` (signed URL or initials `Initials <AB>`, semantics "Initials AB · Role CUSTOMER / KABARIWALA") with camera badge that opens the photo sheet; full name; role chip (semantics "Role CUSTOMER / KABARIWALA"), `StampChip.account` (`ACTIVE` / `PENDING` / `SUSPENDED`) and a `DELETION PENDING` chip when `deletion_requested_at` is set; phone · email caption; a text button "Change photo" (shows "Uploading…" while uploading). Photo sheet: "Take photo" (camera), "Choose from gallery" (`image_picker`), and "Remove photo" when a picture exists (confirm "Remove photo? — Your profile will show your initials instead."). **Personal details card** (`AppCard`): Full name, Phone, City (read-only), Area (`AreaDropdown` / `showAreaPicker`, optional 2–64 characters) and `PrimaryButton` "Save changes" (success snackbar "Profile updated."). **Account status card:** `LedgerRow`s for Status, Role, Member since and Last updated, plus an `InfoNote` with `Admin note: <status_reason>` when present. **PREFERENCES / App & alerts:** Theme (`SegmentedControl`: System, Light, Dark) and the three device-local notification switches with the explanatory line "Preferences are saved on this device; push notifications are not enabled in this version." **MORE / Help & info:** link tiles for Activity & notifications (with unread count), Saved addresses (customers only), Help & FAQ, Contact support, Privacy policy and Terms of use. **Admin:** `AdminEntryButton` only when `isAdmin` is true. **Sign out** as a danger `SecondaryButton` with confirm dialog "Sign out? — You will need to sign in again to request or track pickups." |
| **States** | Loading skeleton; error with Retry; saving; field validation errors; saved snackbar; avatar uploading spinner and an error `StatusBanner` for photo failures (picker permission, 2 MB limit, upload failure) with snacks "Profile photo updated." / "Profile photo removed."; sign-out in progress; admin tile hidden for non-admins (fails closed while loading). |
| **Rules & checks** | Role and account status are never editable. Name 2–80, phone valid Pakistani mobile (`PHONE_INVALID`), city required, area optional and when present 2–64 characters (`Validators.area`; empty clears it in `update_my_profile`). The profile picture is optional, single, JPEG/PNG/WebP under 2 MB and only placed under the caller's `<uid>/` folder; `avatar_path` is written only by `set_my_avatar`/`clear_my_avatar`, and with no picture the avatar shows initials. Theme changes apply immediately through `MaterialApp.themeMode`. Alert switches are device-local only — the copy says so explicitly. Admin status is verified by the server (`is_admin()`); hiding the tile is convenience, not security. |
| **Verification** | `test/features/profile/profile_screen_test.dart`, `test/features/profile/avatar_test.dart`, `test/features/settings/settings_test.dart`, `test/features/auth/session_isolation_test.dart`. Screenshots `12-profile-light.png`, `12-profile-dark.png` (customer) and `21-collector-profile-light.png`, `21-collector-profile-dark.png` (collector) predate the redesign; the redesigned layout is covered by widget tests only (§12.11). |

---

---

### 9.4 Collector Screens

The collector (kabariwala) workspace is the second half of the loop: find open work without seeing customer identity, win a job atomically, start the trip, record actual weights, and track confirmed earnings. All collector screens are reachable only by a collector with `account_status = active`; pending collectors stay on `/pending` and suspended ones on `/suspended`.

#### 9.4.1 Collector Shell

| Field | Detail |
|---|---|
| **Route** | `/collector` branch of `StatefulShellRoute.indexedStack` |
| **Owner** | Sajid (Part A foundation) |
| **Source** | `lib/features/shell/presentation/collector_shell.dart` |
| **Purpose** | Persistent four-tab container for the collector journey. |
| **Entry** | Sign-in / restore for an active collector; `profile.homeRoute` for collectors; approval flip from `/pending`. |
| **Data & state** | `StatefulNavigationShell`; unread count from `notificationsControllerProvider` for the bell on tab headers. |
| **Layout** | `LedgerTabBar` with **Jobs** (`Icons.work_outline`), **Active** (`Icons.local_shipping_outlined`), **Earnings** (`Icons.account_balance_wallet_outlined`), **Profile** (`Icons.person_outline`). Same kraft base, ochre active underline and 48 dp targets as the customer bar. |
| **Rules & checks** | Only tab roots and in-shell children show the bar. Job detail, Weigh, Activity, Support, Help and Profile are full-screen pages pushed above the shell. |
| **Verification** | `test/core/app_router_test.dart`, `test/core/routing_test.dart`; visible in collector screenshots. |

#### 9.4.2 Jobs (Open Pickups)

| Field | Detail |
|---|---|
| **Route** | `/collector/jobs` |
| **Owner** | Hasnain (Part C) |
| **Source** | `lib/features/collector/presentation/collector_jobs_screen.dart`, `collector/application/open_jobs_controller.dart`, `widgets/job_card.dart` |
| **Purpose** | Shows every open pickup in the collector's city as a privacy-safe card (area, date, slot, item count, total weight, estimated value) so the collector can choose work before travelling. |
| **Entry** | Collector shell tab **Jobs**; "Back to jobs" from a job detail or a lost race; notification taps. |
| **Data & state** | `openJobsControllerProvider` calls the `list_open_jobs()` RPC (never a table select), returns `OpenJob` rows (id, slip_no, area, city, pickup_date, slot, item_count, total_grams, estimated_total_paisa, created_at). The screen silently refreshes on a 20-second poll timer, on app resume, on reconnect and after a failed accept; pull-to-refresh is also available. Local state: area filter (a single area or all areas, chosen from the searchable 271-area picker), sort option, and a `_knownIds` set used to flag jobs that arrived since the previous load. |
| **Layout** | `PageHeader` with kicker `OPEN PICKUPS`, title **Jobs near you**, subtitle "No names or addresses until you accept." and the `NotificationBell` as trailing action. A single Area filter chip (tune icon, label "Area", value `All areas` or the chosen area) opens `showAreaPicker(..., allowAll: true)`; a clear action (tooltip "Clear area filter") removes the filter. Sort menu: Soonest first, Heaviest first, Highest value, Area (A–Z); list of `JobCard`s. Each card shows a `NEW` badge for newly arrived jobs, area and city in mono (`G-11 · Islamabad`), pickup date and slot, "`<n> materials · <weight>`", estimated total, and a "View" affordance. Tapping opens `/collector/jobs/<id>`. |
| **States** | Loading skeletons; error "We could not load open pickups." with Retry; empty "No open pickups right now — Pull to refresh or check again in a few minutes."; `COLLECTOR_NOT_ACTIVE` surfaces as an account-state message; filtered-empty shows a clear-filter action. |
| **Rules & checks** | The RPC only returns `requested` bookings with no collector, not created by the caller, in the collector's city. No customer name, phone, address, notes or customer id exists in the payload, so the UI cannot leak them. Client sorting is stable and never changes the data set. `NEW` is a client-side arrival hint (ids not present in the previous list), not a server field. Polling and resume refresh keep the queue current without a Realtime subscription on this list; a lost race is caught on accept and on the detail screen. |
| **Verification** | `test/features/collector/jobs_screen_test.dart`. Screenshots `13-collector-jobs-light.png`, `13-collector-jobs-dark.png`, and TalkBack captures `26-talkback-jobs.png`, `26-talkback-jobs-card.png`, `26-talkback-jobs-focus.png`. |

#### 9.4.3 Job Detail

| Field | Detail |
|---|---|
| **Route** | `/collector/jobs/:id` |
| **Owner** | Hasnain (Part C) |
| **Source** | `lib/features/collector/presentation/collector_job_detail_screen.dart`, `collector/application/job_detail_controller.dart` |
| **Purpose** | Shows one open job in full (still without customer PII), explains what accepting commits the collector to, and performs the atomic accept. |
| **Entry** | Tap a card on Jobs; notification for a new pickup. |
| **Data & state** | `jobDetailControllerProvider(id)` calls `get_open_job(id)`; `acceptJob()` calls `accept_booking(id)`. On success it invalidates open jobs, active jobs and home providers and navigates to `/collector/active`. |
| **Layout** | Title **Pickup details**; `StampChip` status; ledger rows: Area, City, Pickup (date and slot), Items ("`<n>` materials"), Total weight, Estimate in `MoneyText` — the projection deliberately contains no material breakdown, customer identity or address; `InfoNote` "Exact address and customer contact are shared after you accept."; next-step note "Next: accept, call the customer if needed, start your trip, then record the actual weights. Your estimate is Rs <amount>."; `PrimaryButton` "Accept" (label shown as **Accept**). Tapping opens the confirmation dialog: **"Accept this pickup?"** — "You are committing to collect <weight> in <area>. After accepting you can call the customer and see the exact address." with Cancel / Accept. |
| **States** | Loading; error "We could not load this pickup." with Try again; **taken state** when the RPC returns `BOOKING_ALREADY_TAKEN` (or `get_open_job` returns null): "This pickup is no longer available — Another kabariwala may have taken it." with code `BOOKING_ALREADY_TAKEN` and `PrimaryButton` "Back to jobs"; accept in progress (button disabled, spinner). |
| **Rules & checks** | Accept is a single conditional server update; the loser gets the specific message and is returned to Jobs with refreshed data. `COLLECTOR_NOT_ACTIVE` → "Your account is not active yet." The screen never shows identity or address before acceptance, and there is no way to accept without the confirmation dialog. |
| **Verification** | `test/features/collector/job_detail_controller_test.dart`, `job_detail_test.dart`. Screenshots `14-job-detail-light.png`, `14-job-detail-dark.png`. |

#### 9.4.4 Active Jobs

| Field | Detail |
|---|---|
| **Route** | `/collector/active` |
| **Owner** | Hasnain (Part C) |
| **Source** | `lib/features/collector/presentation/collector_active_jobs_screen.dart`, `collector/application/active_jobs_controller.dart`, `widgets/next_action_chip.dart` |
| **Purpose** | The collector's working queue: every pickup assigned to them that is not finished (accepted, in progress, weighed) with the next action called out on each card. |
| **Entry** | Collector shell tab **Active**; after accepting a job; tapping a collector notification; "Back to active pickups" from a completed weigh screen. |
| **Data & state** | `activeJobsControllerProvider` reads the collector's own bookings (`collector_id = uid`) with items and customer contact via RLS, refreshes on pull-to-refresh, resume, reconnect and booking Realtime; also used by Home? (collector has no home — the tab is the landing screen). |
| **Layout** | Kicker `ASSIGNED`, title **Active pickups**; list of job cards, each with status `StampChip`, slip number, area and city, pickup date and slot, customer phone once assigned, Estimate or Final amount depending on state, and a `NextActionChip` (Start trip / Enter weights / Waiting for customer); semantics read as "Pickup <slip> in <area>. <date>. <status>. <Estimate\|Final> Rs <amount>. Next: <action>." Tapping opens `/collector/active/<id>`. |
| **States** | Loading skeletons; error "We could not load your pickups." with Retry; empty "No active pickups — Accepted pickups will appear here."; refresh via pull. |
| **Rules & checks** | "Active" means `accepted`, `in_progress` or `weighed`; completed and cancelled jobs leave the list and appear in Earnings. The next action is derived only from server status: `accepted → Start trip`, `in_progress → Enter weights`, `weighed → Waiting for customer`. |
| **Verification** | `test/features/collector/active_jobs_test.dart`. Screenshots `18-active-jobs-light.png`, `18-active-jobs-dark.png`. |

#### 9.4.5 Weigh Pickup

| Field | Detail |
|---|---|
| **Route** | `/collector/active/:id` |
| **Owner** | Hasnain (Part C) |
| **Source** | `lib/features/collector/presentation/collector_weigh_screen.dart`, `collector/application/weigh_controller.dart`, `widgets/weight_line.dart` |
| **Purpose** | One screen for the three collector steps on an assigned pickup: **Trip** (start), **Weigh** (enter actual weights for every material), and **Confirm** (wait for the customer / see completion). |
| **Entry** | Active jobs card; "Enter weights" chip; accepted job after "Start trip"; notification "Pickup accepted" / "Trip started". |
| **Data & state** | `weighControllerProvider(id)` loads the assigned booking with items and customer contact, starts a booking Realtime stream and provides `startTrip()`, `submitWeights(Map<materialId, grams>)` and `silentRefresh()`. Local `_grams` map is initialised from `actual_grams ?? estimated_grams` per item. |
| **Layout** | Header **Weigh pickup** with status `StampChip` and a 3-step progress indicator labelled **Trip → Weigh → Confirm** with semantics "Step N of 3: <label>". Customer card (name, `Customer phone <phone>` with Call and WhatsApp buttons; prefilled messages "Assalam-o-Alaikum, regarding your pickup <slip>."), pickup summary (date, slot, "`<area> · <city>`"). Items section (`ITEMS`, kicker "Estimated — adjust to actual weight", `InfoNote`: "The customer estimate is a guide only. Enter what the scale shows; SmartKabari recalculates the final total.") with a `WeightLine` per material: material name, `PriceTag`, "Est. <weight>", editable `KgField` (0–500 kg, kg/g unit toggle, preset chips 0 g, 500 g, 1 kg, 5 kg, 10 kg, helper "Tap a preset or switch kg/g. Enter 0 if not handed over."). When reading recorded weights the same rows render read-only with "Actual <weight>" and the server line total. Footer: `InfoNote` "Final amount is calculated after you record weights." and tip "Double-check the scale for every material before recording. The customer will see the same server-calculated total and confirm the cash payment." Primary button by state: **Start trip**, **Record weights**, or a waiting state. |
| **States** | Loading; error "We could not load this pickup." with Retry; `NOT_PARTICIPANT` → "This pickup is not assigned to you. Only the kabariwala who accepted it can record weights."; not-startable state "This pickup is not ready for weighing"; start-trip pending; weigh form; submitting; `INVALID_QUANTITY` → "Weights must be between 0 and 500 kg."; `INVALID_STATE` → "This pickup already moved on." with Refresh; `COLLECTOR_NOT_ACTIVE` → "Your account is not active yet."; **weighed** state: recorded rows plus "SERVER-CALCULATED TOTAL / Final total" and "Waiting for the customer to confirm."; **completed** state (reached live while on the screen, `_sawWeighed` true): "Pickup completed — The customer confirmed the cash payment. This pickup is now in your earnings ledger." with "Back to active pickups". |
| **Rules & checks** | Starting the trip calls `start_booking` (`accepted → in_progress`). Recording weights sends a map covering **every** booked material (UI guard `map.length == booking.items.length`; server rejects missing, extra or duplicate ids with `INVALID_QUANTITY`), each 0–500,000 g. The client never sends a line or final total; the `submit_weights` return value becomes the displayed server total. Zero is valid and means the material was not handed over. Call and WhatsApp use `ContactLauncher` (`url_launcher`); failure to open shows "Could not open the dialer." / "Could not open WhatsApp." |
| **Verification** | `test/features/collector/weigh_test.dart`. Screenshots `15-weigh-accepted-light.png`, `15-weigh-accepted-dark.png`, `16-weigh-input-light.png`, `16-weigh-input-dark.png`, `19-weighed-light.png`, `19-weighed-dark.png`, 200% text-scale captures `17-weigh-200-light.png`, `17-weigh-200-dark.png`, `17-weigh-200-cta-light.png`, `17-weigh-200-bottom-light.png`, and TalkBack captures `27-talkback-weigh.png`, `27-talkback-weigh-start.png`, `27-talkback-weigh-focus.png`. |

#### 9.4.6 Earnings

| Field | Detail |
|---|---|
| **Route** | `/collector/earnings` |
| **Owner** | Hasnain (Part C) |
| **Source** | `lib/features/collector/presentation/collector_earnings_screen.dart`, `collector/application/earnings_controller.dart` |
| **Purpose** | The collector's money ledger: totals for today, this week, this month and all time, with every confirmed pickup grouped by day and linked to its receipt. |
| **Entry** | Collector shell tab **Earnings**; after a customer confirms a pickup. |
| **Data & state** | `earningsControllerProvider` reads the collector's own `transactions` joined to booking details (`collector_id = uid` via RLS), groups entries by `paid_at` day, computes period totals in Dart from integer paisa, and supports slip search. Refresh on pull-to-refresh, resume, reconnect and Realtime. |
| **Layout** | Kicker `LEDGER`, title **Earnings**; summary cards for **Today** and **This week**; `SegmentedControl` period filter **Today / Week / Month / All** with the semantics label "Earnings period"; active-period header "`<Period> earnings Rs <total>`" and "`<n>` completed pickups"; search field "Search by slip number"; day-grouped list of entries: line total, slip number, "paid on" date, status, and a "View receipt" action per entry. |
| **States** | Loading skeletons; error "We could not load your earnings." with Retry; empty "No earnings yet — Earnings appear here after a customer confirms a pickup."; search/period-empty "No earnings match this view — Try another period or clear the slip number search." with "Show all earnings"; pull-to-refresh. |
| **Rules & checks** | Only transactions created by `confirm_booking` exist, so an entry is always a completed, customer-confirmed payment. Amounts are read from `transactions.amount_paisa` (server-copied from `final_total_paisa`), never recalculated. Day grouping uses local dates of `paid_at`; "Today" and "Week"/"Month" boundaries are computed from the device's local calendar. |
| **Verification** | `test/features/collector/earnings_test.dart`. Screenshots `20-earnings-light.png`, `20-earnings-dark.png`. |

#### 9.4.7 Profile — Collector Mode

The shared Profile screen is described in §9.3.11. In collector mode the same `ProfileScreen` renders these additional or different elements:

| Element | Collector-mode behaviour |
|---|---|
| Identity card | Same 96 dp `ProfileAvatar` and photo sheet (initials or signed URL), role chip `KABARIWALA`, `StampChip.account` (`ACTIVE` / `PENDING` / `SUSPENDED`), "Change photo" / "Uploading…" caption |
| Personal details card | Same fields (Full name, Phone, City read-only, Area picker, 2–64 characters) and `update_my_profile` call |
| Account status card | Same Status / Role / Member since / Last updated rows and `Admin note: …` when the admin gave a reason |
| **Your record** section | Collector statistics card: completed jobs count, total earnings, and approval status. While loading a skeleton is shown; on failure "Could not load your jobs and earnings total right now." Values come from the collector's own bookings and transactions. |
| Preferences | Same Appearance selector and alert switches (device-local) |
| Link tiles | Activity & notifications (with unread count), Help & FAQ, Contact support, Privacy policy, Terms of use. **Saved addresses is hidden** for collectors. |
| Admin entry | Shown only if the signed-in collector is also in `admin_users` (unusual, but allowed by the server check). |
| Sign out | Same confirm dialog; returns to `/welcome` or `/login` through the router gate. |

**Verification:** `test/features/profile/profile_screen_test.dart`, `test/features/settings/settings_test.dart`. Screenshots `21-collector-profile-light.png`, `21-collector-profile-dark.png`.

---

### 9.5 Shared, Support and Admin Screens

#### 9.5.1 Notification Bell and Activity & Notifications

| Field | Detail |
|---|---|
| **Route** | Bell is a widget on the Customer Home and collector Jobs headers; full feed at `/activity` |
| **Owner** | Sajid (Phases 1–3) |
| **Source** | `lib/features/notifications/presentation/notification_bell.dart`, `activity_screen.dart`, `notifications/application/notifications_controller.dart` |
| **Purpose** | In-app feed of pickup and account events produced by database triggers, with unread count, grouping by day, mark-read actions and role-aware navigation. There is no push notification. |
| **Entry** | Bell icon on Customer Home and collector Jobs headers; Profile → "Activity & notifications"; notification rows generated by `notify_booking_events` and `notify_account_status`. |
| **Data & state** | `notificationsControllerProvider` lists the caller's `notifications` rows newest first and subscribes to the `notifications` Realtime stream (added in migration `0013`). `notificationActionsProvider` calls `mark_notification_read(id)` and `mark_all_notifications_read()` and invalidates the list/unread count. |
| **Layout** | **Bell:** icon button with a numeral badge for unread count and semantic label "Activity, <n> unread" (or "Activity"); minimum 48 dp. **Activity screen:** sheet-style page with title **Activity**, `NOTIFICATIONS` kicker, a "Mark all read" action (shows "Marking…" while pending), and sections grouped **Today**, **Yesterday**, **Earlier**. Each row has a kind icon, title, body, relative time, an unread dot with semantics "Unread" and `"<title>. <body>"` merged semantics; tapping marks the row read (failure still opens the destination). |
| **Kinds and icons** | `booking_requested` (`Icons.receipt_long_outlined`), `booking_accepted`, `booking_started`, `booking_weighed` (`Icons.scale_outlined`), `booking_completed` (`Icons.task_alt`), `booking_cancelled`, `account_approved`, `account_rejected`, `account_suspended`, `account_reactivated`, `support_update`, `system`. |
| **Navigation on tap** | If the notification has a `booking_id`: for a collector it navigates to `/collector/active`; for a customer, `booking_completed` pushes the receipt `/customer/pickups/<id>/receipt`, every other booking kind pushes the pickup detail `/customer/pickups/<id>`. Rows without a booking id (account/support kinds) only mark themselves read. |
| **States** | Loading skeleton; error "We could not load your activity." with Retry; empty "No activity yet — Pickup updates and account messages will appear here."; "Mark all read" failure → "Could not mark notifications as read."; unread/read styling. |
| **Rules & checks** | Rows can only be created by triggers (and `request_account_deletion` for its confirmation). Clients only read their own rows and flip `read_at` through the two RPCs; there is no insert/update/delete grant. Trigger functions return early when the status is unchanged, so one transition produces one notification per recipient. |
| **Verification** | `test/features/notifications/activity_test.dart`. No device screenshot yet (§12.11). |

#### 9.5.2 Support

| Field | Detail |
|---|---|
| **Route** | `/support` |
| **Owner** | Sajid (Phases 1–3) |
| **Source** | `lib/features/support/presentation/support_screen.dart`, `support/application/support_controller.dart` |
| **Purpose** | Lets a signed-in user send a support request, see the history and status of past requests, and request or cancel account deletion. |
| **Entry** | Profile → "Contact support"; Home → "Support" shortcut; Help & FAQ → "Contact support" (signed in); Booking detail → "Report an issue with this pickup" (opens support with the pickup category); Help & FAQ → "Contact support". |
| **Data & state** | `supportControllerProvider` lists the caller's `support_requests` rows (RLS) and exposes `createSupportRequest(category, subject, message)`, `requestAccountDeletion(reason)` and `cancelAccountDeletion()`. Profile state (`currentProfileProvider`) supplies `deletion_requested_at`. |
| **Layout** | Title **Help & support**. `CONTACT / Send a message` form: Category (`SegmentedControl` or chips: Account, Pickup, Payment, Bug, Other), Subject, Message (multi-line), `PrimaryButton` "Send to support". `HISTORY / Your requests` list: each row shows subject, category and a status chip (Open, In review, Resolved) plus "Reply from support" when `admin_note` exists; createdAt date. `ACCOUNT` section: if no pending deletion — explanation "Requesting deletion asks support to close your account. Your pickup history may be kept where required for records." and a danger-outlined button "Request account deletion"; if pending — a "Deletion requested" banner with "Requested on <date time>. Support will contact you before anything is removed. You can cancel this request at any time." and "Cancel deletion request". Deletion dialog: title **Request account deletion**, helper "Tell us the reason in 10 to 1000 characters.", Reason field, `InfoNote` "This does not delete your account immediately. Support will review the request and contact you.", buttons "Send deletion request" / "Cancel". Cancel confirmation: "Keep your account? — Your pending deletion request will be cancelled." with "Keep account". |
| **States** | Loading history; history error "We could not load your support requests." with Retry; empty "No requests yet. Messages you send appear here."; form validation errors; sending; success snackbar "Support request sent. We will reply in Activity."; send failure "Could not send your request. Please retry."; deletion requested snackbar "Account deletion requested. Support will review it."; cancel success "Deletion request cancelled."; failures "Could not send the request. Please retry." / "Could not cancel the request." |
| **Rules & checks** | Category one of `account, pickup, payment, bug, other` (`INVALID_CATEGORY`); subject 3–120 ("Enter a subject between 3 and 120 characters."); message 10–1000 ("Describe the issue in 10 to 1000 characters."); at most 10 non-resolved requests per user (`TOO_MANY_REQUESTS` → "You already have several open requests. Wait for a reply or resolve them first."). Deletion reason 10–1000 characters; a pending deletion sets `profiles.deletion_requested_at`, inserts an `account` support ticket with subject "Account deletion request", and inserts a `support_update` notification "Deletion request received". A second request raises `ALREADY_REQUESTED`. Cancelling clears the timestamp but leaves history intact. |
| **Verification** | `test/features/support/support_test.dart`; RPC semantics in migration `0013`. No device screenshot yet. |

#### 9.5.3 Help & FAQ

| Field | Detail |
|---|---|
| **Route** | `/help` |
| **Owner** | Sajid (Phase 5) |
| **Source** | `lib/features/support/presentation/help_screen.dart` |
| **Purpose** | Plain-language guide to how prices, estimates, cash confirmation, cancellations, weighing and accounts work, tailored to the signed-in user's role. |
| **Entry** | Welcome footer; Profile → "Help & FAQ"; Help link on legal pages; signed out from `/help` is allowed by the router. |
| **Data & state** | `currentProfileProvider` (role) to choose the FAQ set. Static content. |
| **Layout** | App bar "Help & FAQ". `GUIDE / Common questions` header; `InfoNote` "Showing answers for customers." or "Showing answers for kabariwalas." when signed in (no note when signed out); `ExpansionTile` list of questions and answers. `STILL STUCK? / Contact support` section with `InfoNote` "Send us a message from the app and we will reply in your Activity feed. Include your slip number for pickup issues." and either a `PrimaryButton` "Contact support" (signed in) or a lock note "Sign in to contact support and track your requests." (signed out). Footer: `PerforatedDivider`, "Privacy policy", "Terms of use". |
| **Content** | **Customer (6):** How are prices decided? · Is the estimate the final amount? · When do I pay? · Can I cancel a pickup? · What if the weights look wrong? · Where can I find my receipts? **Collector (5):** Who can see open pickups? · What happens after I accept? · How do I record weights? · When do I get paid? · Why is my account pending? Signed-out visitors see the customer set without the role note. |
| **States** | Static; role-dependent content; signed-in/out CTA variant. |
| **Rules & checks** | The answer text matches implemented behaviour: estimates are not offers; final totals are server-calculated; cash is paid at pickup; cancellation is allowed while waiting or after assignment but before weighing starts; weights that look wrong should not be confirmed and can be reported. |
| **Verification** | `test/features/support/support_test.dart`. No device screenshot yet. |

#### 9.5.4 Privacy Policy and Terms of Use

| Field | Detail |
|---|---|
| **Route** | `/privacy` and `/terms` |
| **Owner** | Sajid (Phase 5) |
| **Source** | `LegalScreen(kind: LegalKind.privacy \| LegalKind.terms)` in `lib/features/support/presentation/help_screen.dart` |
| **Purpose** | Short, plain-language privacy and terms summaries that can be read before signing up or signing in. |
| **Entry** | Welcome footer; Help & FAQ footer; Profile → "Privacy policy" / "Terms of use". Reachable while signed out (router allowlist) and while signed in. |
| **Data & state** | Static content; no providers. |
| **Layout** | App bar titled "Privacy policy" or "Terms of use"; `PAPER TRAIL`-style editorial header with `SectionHeader` and numbered/labelled sections on `PaperScaffold`; links between the two documents. |
| **Privacy sections** | What we collect · How we use it · Who can see it · Storage and security · Your choices · Contact. |
| **Terms sections** | Using SmartKabari · Rates and estimates · Cash payment · Kabariwala accounts · Cancellations and issues · Changes. |
| **Rules & checks** | The text matches implementation: data collected is name, mobile, email, area, city, entered or saved pickup addresses, pickup details and weights, support messages; contact details are shared with the assigned kabariwala only after acceptance (first name, phone, address); RLS and RPC-only writes are stated; account deletion is a request workflow; cash is paid at pickup and the customer confirms the server-calculated final amount. |
| **Verification** | `test/features/support/support_test.dart` (legal screens render and are reachable signed out); `test/core/routing_test.dart` (signed-out allowlist). No device screenshot yet. |

#### 9.5.5 Admin Review Console

| Field | Detail |
|---|---|
| **Route** | `/admin` (hidden; not linked for ordinary users) |
| **Owner** | Sajid (Phase 0) |
| **Source** | `lib/features/admin/presentation/admin_review_screen.dart`, `admin/presentation/admin_entry_button.dart`, `data/supabase/supabase_admin_repository.dart`, `domain/models/admin_models.dart` |
| **Purpose** | A server-guarded console for allowlisted admins to review kabariwala accounts (approve, reject, suspend, reactivate) with a mandatory reason, a row lock and an append-only audit log. |
| **Entry** | Profile → `AdminEntryButton` ("Admin review", `Icons.verified_user_outlined`), visible only when `adminStatusProvider` is true; direct `/admin` route allowed only for admins by the router; every RPC re-checks `public.is_admin()` anyway. |
| **Data & state** | `adminStatusProvider` (RPC `is_admin()`, fails closed to `false` while loading/error); `adminRepositoryProvider` methods `listCollectors(status)`, `reviewCollector(id, action, reason)`, `listAudit(limit)`. Local state: selected tab, in-progress row id, error banner. |
| **Layout** | `PageHeader` with kicker `ADMIN`, title **Kabariwala review**, a back button and a refresh `IconButton`. If the server says not admin: `EmptyState` "Admins only — This area is for authorised SmartKabari admins." with Back. Otherwise a dense `SegmentedControl` (semantics label "Review queue") with four tabs: **Pending**, **Active**, **Suspended**, **Audit log**. Queue tabs list `AppCard` rows for each `AdminCollector`: a 40 dp `ProfileAvatar` (initials), full name, `StampChip.account(compact: true)`, phone and city (`<phone> · <city>`), email, "Email verified" / "Email not verified", "Joined <date>", "Approved <date>" when present, "Last reason: <status_reason>" when present; equal-width action buttons appropriate to the tab — **Reject** and **Approve** on Pending, **Suspend** on Active, **Reactivate** (primary, with icon) on Suspended. A short note says decisions are recorded in the audit log. Audit log tab lists `AdminAuditEntry` rows as `AppCard`s: "<Action>: <target label>", "<old status> → <new status> · by <admin label>", timestamp in mono ("d MMM y · HH:mm"). |
| **Action dialog** | Title "<Action> <collector full name>?"; line "<email>\n<city>"; "Reason (required)" multi-line field; helper "Recorded in the admin audit log."; validation "Enter a reason between 3 and 300 characters."; Cancel and the action button (danger styling for Reject/Suspend). |
| **States** | Admin check loading (neutral, no console); not admin (fails closed); queue loading skeleton; queue error shown in a `StatusBanner` (tone error, message "Could not load the review queue.", action "Try again"); empty queue "No <tab> accounts — Collector accounts in this state will appear here."; empty audit "No audit entries yet — Every approval, rejection and suspension is recorded here."; row action in progress (row locked, buttons disabled); success snackbar "<Name> <action past tense>. Audit entry recorded."; error snackbar "Could not update this account."; mapped errors `FORBIDDEN`, `INVALID_ACTION`, `INVALID_REASON`, `INVALID_STATE`, `NOT_FOUND`, `VERIFY_FAILED`. |
| **Rules & checks** | Reason trimmed 3–300 characters. Admin cannot act on own account (`FORBIDDEN`). Legal transitions only: `approve` pending → active (sets `approved_at`, `approved_by`); `reject` pending → suspended; `suspend` active → suspended; `reactivate` suspended → active. The target row is locked `for update`; one audit row is written in the same transaction as the status change. An approval or reactivation notifies the collector, and the pending collector's screen flips via the `profiles` Realtime stream. On success the queue and audit providers are invalidated. |
| **Verification** | `test/features/admin/admin_review_test.dart`; 32/32 live admin authorisation probes (§12.8). No device screenshot yet. |

#### 9.5.6 Dev Gallery (Debug Only)

| Field | Detail |
|---|---|
| **Route** | `/dev/gallery` (registered only in debug builds; guarded by `kDebugMode` in the router) |
| **Owner** | Sajid (Part A) |
| **Source** | `lib/features/gallery/presentation/dev_gallery_screen.dart` |
| **Purpose** | A visual reference sheet for the Kraft Ledger system: palette swatches, type scale, buttons, fields, status stamps, slip and receipt specimens. Used during implementation and design review; not part of the user journey. |
| **Entry** | Developer-only route; no user-facing link. |
| **Layout** | Title "Design gallery" with "Use light theme" / "Use dark theme" toggles. Sections: `BRAND` (`BrandMark` emblem at 56 dp, wordmark at 48 dp and hero at 120 dp); `PALETTE / Kraft Ledger` (paper, paperRaised, ink, inkSoft, rule, forest/moss, ochre, kraft, rust, teal swatches); `TYPE / Type scale`; `CONTROLS / Buttons` (Primary action, Loading, Disabled, Secondary action, Danger action); `INPUTS / Fields`; `SEGMENTS` (a `SegmentedControl` demo); `QUICK ACTIONS` (an `ActionGrid` with four `ActionTile`s); `STATUS / Stamps` (six booking statuses plus `StampChip.account` PENDING/ACTIVE/SUSPENDED); `AVATARS` (`ProfileAvatar` at 32/48/72 dp, with camera badge and uploading states); `BANNERS` (`StatusBanner` in info, success, warning and error tones); `LEDGER / Slips and receipt` (a sample `WeighSlipCard` with slip `SK-261206-0001`, address "House 12, Street 4, G-11/3", item newspaper, and a sample receipt `SKR-261206-0001`). |
| **Rules & checks** | Excluded from release routing; uses only tokens and shared widgets, so it doubles as a compile-time check that the design system is self-contained. |
| **Verification** | `test/core/widgets_semantics_test.dart` covers shared widgets; no dedicated gallery test or screenshot. |

#### 9.5.7 Placeholder Screen (Not Routed)

| Field | Detail |
|---|---|
| **Route** | None |
| **Owner** | Sajid (Part A scaffold) |
| **Source** | `lib/features/shared/presentation/placeholder_screen.dart` |
| **Purpose** | A scaffold left from the initial repository layout that prints "This workspace is ready for its owner to implement." It is not referenced by the router in `v1.1.0` and no shipped route shows it. |
| **Rules & checks** | Kept for historical completeness of the feature tree; it is not reachable by users. Could be removed in a cleanup without behaviour change. |
| **Verification** | Static inspection (`app_router.dart` has no import or route for it). |

---

---

## 10. Core Features Documentation

This chapter explains each core feature end-to-end: what the user can do, how the client talks to the server, what the database enforces, which edge cases are handled, and where the behaviour is tested. The ten features of the original loop (10.2–10.9 and 10.10) exist in `v1.0.0`; the surrounding product features (10.11–10.15) were added for `v1.1.0` on top of the same rules.

### 10.1 Feature Overview

| # | Feature | Status in v1.1.0 | Primary actor | FRs |
|---|---|---|---|---|
| F1 | Authentication and email verification (link-first) | Shipped | Visitor / user | FR-01–03, FR-26, FR-31–33 |
| F2 | Collector approval and Admin review | Shipped | Pending collector / admin | FR-04, FR-27, FR-28, FR-34–36 |
| F3 | Catalogue and reference pricing | Shipped | Customer, collector | FR-06–08 |
| F4 | Estimate calculator | Shipped | Customer | FR-09 |
| F5 | Pickup request with price snapshot | Shipped | Customer | FR-10–12 |
| F6 | Open jobs and atomic accept | Shipped | Active collector | FR-14–16 |
| F7 | Active jobs, trip start and weighing | Shipped | Assigned collector | FR-17–19 |
| F8 | Confirmation, receipt and earnings | Shipped | Customer / collector | FR-20–23 |
| F9 | Realtime, activity feed and notifications | Shipped | Both roles | FR-25, FR-37 |
| F10 | Saved addresses | Shipped | Customer | FR-38 |
| F11 | Support and account deletion | Shipped | Both roles | FR-39, FR-40 |
| F12 | Onboarding, settings and preferences | Shipped | Visitor / user | FR-41–43, FR-45–47 |
| F13 | Offline handling and error mapping | Shipped | Both roles | FR-44 |
| F14 | Accessibility and inclusion | Shipped | Both roles | NFR (accessibility) |
| F15 | History, cancellation and search | Shipped | Customer / collector | FR-13, FR-24, FR-45, FR-46 |

**The core loop at a glance**

```mermaid
sequenceDiagram
  actor C as Customer
  actor K as Collector
  participant APP as Flutter app
  participant DB as Supabase (Postgres + RLS + RPC)

  C->>APP: Estimate (local, no writes)
  C->>APP: Request pickup (address, date, slot, items)
  APP->>DB: rpc create_booking(...)
  DB-->>APP: booking id (status requested, slip_no, estimated_total)
  K->>APP: Open Jobs
  APP->>DB: rpc list_open_jobs()
  DB-->>APP: reduced projection (area, slot, kg, estimate, no PII)
  K->>APP: Accept
  APP->>DB: rpc accept_booking(id)
  DB-->>APP: ok (one winner) or BOOKING_ALREADY_TAKEN
  DB-->>C: Realtime booking row changed → "Kabariwala assigned"
  K->>APP: Start trip
  APP->>DB: rpc start_booking(id)
  K->>APP: Enter actual kg for every material
  APP->>DB: rpc submit_weights(id, items)
  DB-->>APP: final_total_paisa (server-calculated from snapshot)
  C->>APP: Review weights and confirm cash
  APP->>DB: rpc confirm_booking(id)
  DB-->>APP: status completed + one transaction (receipt_no)
  Note over DB: Triggers notify both sides at each transition
```

---

### 10.2 Authentication and Email Verification

**User capabilities.** A visitor can create a customer or collector account, verify their email, sign in, recover a forgotten password and sign out. A returning user with a stored session is restored on launch.

**How it works**

1. **Sign-up.** `SignUpScreen` validates the form (name 2–80, Pakistani phone `^(\+92\|0)3[0-9]{9}$`, email shape, password ≥ 8) and calls `AuthController.signUp(...)`. This calls Supabase Auth `signUp` with `emailRedirectTo: smartkabari://auth-callback` and metadata `{full_name, phone, role}`. The database trigger `handle_new_user` on `auth.users` creates the `profiles` row in the same operation, trims the name, validates the phone again, defaults roles to `customer`, and forces `collector → account_status = pending`.
2. **Result handling.** The repository returns `bool hasSession`. On the live project email confirmation is enabled, so normally there is no session yet and the app routes to `/verify-email?email=…`. If a session exists immediately (confirmation disabled in a development project), `AuthController` refreshes the profile and the router sends the user to their role home or `/pending`.
3. **Verification (link-first).** The check-inbox screen explains that the confirmation link must be opened on the same phone. Android delivers `smartkabari://auth-callback?code=…` to `MainActivity` (manifest intent filter). `Supabase.initialize` uses `AuthFlowType.pkce` with `detectSessionInUri: true`, exchanges the code for a session, and the profile then loads. If the collector profile is `pending`, the router lands on `/pending`.
4. **Resend and re-check.** "Resend email" calls `resendSignupEmail(email)` and starts a 60-second cooldown; rate-limit failures map to the retryable message "Too many attempts. Wait a minute, then try again." "I've opened the link" re-reads the current session and profile through `refresh()`.
5. **Optional code mode.** When the app is built with `--dart-define=AUTH_EMAIL_OTP=true` and the Supabase templates include `{{ .Token }}`, the same screens show a 6-digit code field. `verifySignupOtp(email, code)` verifies it; error text switches between link wording and code wording based on `AuthConfig.emailOtpEnabled`.
6. **Sign-in.** `AuthController.signIn(email, password)` returns `AppFailure?` (null on success) so the screen can show mapped errors inline. `email_not_confirmed` navigates to the verify screen with the email prefilled rather than only showing a banner.
7. **Password recovery.** `requestPasswordReset(email)` stores the PKCE verifier with a `/passwordRecovery` suffix. When the recovery link is opened — even on a cold start before the widget tree exists — `RecoveryAwarePkceStorage` notices that suffix while GoTrue reads the verifier and sets `PasswordRecoverySignal.pending`. `main.dart` then overrides `passwordRecoveryActiveProvider` to true before the first frame; `app.dart` also listens to `passwordRecoveryEventsProvider` for warm links. The router allows only `/reset-password` while the flag is set. `updatePassword(password)` sets the new password and the user stays signed in; `cancelPasswordRecovery()` signs out and clears the flag.
8. **Profile loading.** `AuthController.build()` checks the local session, fetches the profile, and exposes `AsyncValue<Profile?>`. A missing profile for a valid session (for example, a legacy row) is handled as an error state with Retry rather than crashing.
9. **Sign-out and session isolation.** `signOut()` clears the local session and returns to the signed-out gate. `adminStatusProvider` and profile streams rebuild per user id (`authSessionProvider`), and the router listens to auth changes, so a second user on the same device never sees the first user's cached admin status, profile or data. This is covered by `session_isolation_test.dart`.

**Edge cases handled:** empty fields; invalid phone/email/weak password; duplicate email (`user_already_exists`); wrong credentials; unverified login; expired or reused link (`otp_expired`); rate limits; offline during submit (mapped retryable error, form state kept); a user with a session but no profile; recovery link opened when the app is already running; "Cancel and sign out" during recovery.

**Where it lives:** `lib/features/auth/application/auth_controller.dart`, `lib/data/supabase/supabase_auth_repository.dart`, `lib/data/supabase/error_mapper.dart`, `lib/core/auth/recovery_pkce_storage.dart`, `lib/core/config/auth_config.dart`, `lib/main.dart`, `lib/app.dart`, `android/app/src/main/AndroidManifest.xml`, auth screens.

**Verification:** `auth_controller_test.dart`, `auth_error_mapper_test.dart`, `auth_screens_test.dart`, `login_error_feedback_test.dart`, `session_isolation_test.dart`, `test/core/recovery_pkce_storage_test.dart`. Live demo: the demo accounts in the live project are already confirmed.

---

### 10.3 Collector Approval and Admin Review

**User capabilities.** New collectors wait on `/pending` until an allowlisted admin approves or rejects them; active collectors can be suspended with a reason and later reactivated. Admins review accounts from a hidden in-app console and can inspect every decision in an audit log.

**Server model**

| Piece | Role in the feature |
|---|---|
| `profiles.account_status` (`pending`, `active`, `suspended`) | The single source of truth for what a collector may do |
| `profiles.approved_at`, `approved_by`, `status_reason`, `status_updated_at` | Review metadata added in migration `0012`; `status_reason` is 3–300 characters when present |
| `admin_users (user_id, note, created_at)` | Allowlist seeded only through SQL; RLS lets a user read only their own row; no write grants |
| `is_admin()` | Stable SQL function: caller's `auth.uid()` exists in `admin_users` |
| `admin_list_collectors(p_status)` | Admin-only queue; joins `auth.users` for email and `email_confirmed_at`; ordered pending → suspended → active then newest first |
| `admin_review_collector(p_collector_id, p_action, p_reason)` | Admin-only decision with row lock, transition checks, self-action block, metadata update and one audit row |
| `admin_list_audit(p_limit)` | Admin-only recent audit entries joined with admin and target labels |

**Legal transitions**

| Action | From | To | Side effects |
|---|---|---|---|
| `approve` | `pending` | `active` | sets `approved_at = now()`, `approved_by = auth.uid()`; trigger notifies collector "Kabariwala account approved" |
| `reject` | `pending` | `suspended` | stores reason; notifies "Kabariwala application not approved" with the reason |
| `suspend` | `active` | `suspended` | stores reason; notifies "Kabariwala account suspended"; if the collector is using the app, the router moves them to `/suspended` |
| `reactivate` | `suspended` | `active` | sets `approved_at/by`; notifies "Kabariwala account reactivated" |

**Decision function order of checks** (from migration `0012`): caller is admin (`FORBIDDEN`) → target id not null (`NOT_FOUND`) → target is not the caller (`FORBIDDEN`) → action in the four allowed values (`INVALID_ACTION`) → trimmed reason length 3–300 (`INVALID_REASON`) → `select … from profiles where id = target for update` exists and role is `collector` (`NOT_FOUND`) → transition legal for the current status (`INVALID_STATE`) → update profile, insert `admin_audit_log` row. Everything runs in one transaction, so a failed decision never leaves a half-written state or a stray audit row.

**Live experience**

- **Pending collector.** `/pending` shows the verified banner, approval status, last checked time, Refresh status and Sign out. It refreshes on pull, on resume, on tapping refresh, and automatically when `profiles` Realtime reports the status change (the `profiles` table was added to the `supabase_realtime` publication in `0012`).
- **Admin console.** `/admin` is reachable only when `adminStatusProvider` (the `is_admin()` RPC) resolves true; the entry button appears in Profile only for admins. Non-admins who type the route are redirected to their home, and even a forged RPC call returns `FORBIDDEN`. The console shows Pending / Active / Suspended tabs plus Audit log, shows whether the collector's email is verified, and requires a reason for every action through a confirmation dialog. Row actions are disabled while pending.
- **Audit log.** Each decision writes one immutable row: admin id, target user id, action, old status, new status, reason, timestamp. The Audit log tab lists the most recent entries with human-readable labels and timestamps. There is no client write grant on `admin_audit_log`.

**Why an allowlist instead of a role.** `user_role` has only `customer` and `collector`. If `admin` were a profile role, any future write-path mistake could let a client promote itself. An allowlist table with no client writes and a server-checked function keeps admin privilege outside the data the client can influence.

**Verification:** `test/features/admin/admin_review_test.dart`; 32/32 live authorisation probes (§12.8) covering non-admin calls to each admin RPC, self-action, bad actions, bad reasons, invalid transitions and audit visibility. Migrations `0012`; tests in §12.5 confirm RLS and grants on the new tables.

---

### 10.4 Catalogue and Reference Pricing

**User capabilities.** Any signed-in user can browse active materials with their current reference price per kg, search by text, filter by category, sort, open a material detail with accept/not-accept guidance and worked examples, and see how fresh the price list is.

**Pricing model.** `materials` holds the 78 active materials across 10 categories. `material_prices` is append-only history: each row has `price_per_kg_paisa` (100 … 100,000,000) and `effective_from`. A price is never updated in place. The view `material_current_prices` (`security_invoker = true`) returns one row per active material with the latest price whose `effective_from <= now()`, exposing both the `0009` spec column names (`material_id`, `price_updated_at`) and legacy ones. Changing a rate is a single operator SQL insert, for example:

```sql
insert into public.material_prices (material_id, price_per_kg_paisa)
select id, 3200 from public.materials where slug = 'newspaper';
```

The next `create_booking` snapshots the new rate; existing bookings keep their snapshot.

**Client logic.** `CatalogController` loads the view through `CatalogRepository`, holds the list, and derives filtered and sorted views in the controller so the widgets stay simple. Search is case-insensitive over name/slug/category; category chips map to the 10 categories and a selected category shows its safety note; sort options are Listed order (`sort_order`), Name A–Z, Price high to low and Recently updated. Home's rate strip uses `curatedPriceStrip` so the six shown materials cover a spread of categories. `relativePriceAge` formats the newest `price_updated_at` as a compact age ("updated 2 h ago") on Catalogue, Home, Material detail and PriceTag contexts.

**Truthfulness rules.** Everywhere the price appears it is labelled "Reference price" or "Reference rates" and paired with the sentence that the final price uses the weight recorded at pickup. The material-detail examples (`1 kg`, `10 kg`) are computed with the same integer rounding function as the server. The seed contains plausible demo values, not live market data, and the report says so.

**Verification:** `catalog_controller_test.dart`, `catalog_screen_test.dart`, `category_meta_test.dart`, `material_detail_test.dart`; screenshots `04-catalog-*.png`, `05-material-detail-*.png` (v1.0.0, before the redesign).

---

### 10.5 Estimate Calculator

**Purpose.** Answer "what is my scrap worth right now?" in under a minute without writing anything to the server.

**Behaviour.** The user adds 1–8 materials (picker sheet excludes already-added materials and enforces the cap), enters a weight in kilograms per material (0.1–500 kg, up to three decimals, converted with `(kg × 1000).round()`), and sees a per-line and total estimate. Line totals use `Pricing.lineTotalPaisa(grams, pricePerKgPaisa) = (grams * price + 500) ~/ 1000`, the same half-up rule as SQL. The total is shown in `moneyXl` with the persistent note: "Estimate only — the final amount is calculated by the server after weighing and cannot be paid out from this screen."

**Draft persistence.** `EstimateDraftStore` (backed by `SharedPreferences`) saves the lines as they change; `initialEstimateDraftProvider` is overridden in `main.dart` with the preloaded draft. On the next launch the draft is restored. Clearing all lines leaves an empty estimate.

**Hand-off.** "Continue to request" passes the lines through `state.extra` and keeps the draft; Request pickup prefills materials and weights. Material detail's "Estimate with this" adds the material and opens Estimate. Receipt's "Book again" starts a new estimate from a completed booking's items.

**Why local-only.** An estimate is a calculator, not an offer. Keeping it local means no half-formed server data, no stale estimate rows and zero writes. The first server-side computation happens only when the customer submits a real pickup request.

**Verification:** `estimate_screen_test.dart`, pricing cases in `formatting_test.dart`; screenshots `06-estimate-*.png`.

---

### 10.6 Pickup Request

**Purpose.** Convert an estimate into a real, server-validated booking with a price snapshot and an estimated total.

**Input.** `CreateBookingInput` carries only user intent: `addressLine`, `area`, `city` (fixed "Islamabad"), `pickupDate` (calendar `DateTime`), `slot`, `notes?`, and `items` (`BookingItemInput`: `materialId`, `estimatedGrams`). No id, no role, no status, no price, no total, no timestamp.

**Client validation and UX**

- Address 10–160 characters; area chosen from the searchable area picker (`showAreaPicker`: 271 areas in six groups, or typed "Other") and validated by `Validators.area` (2–64 characters; empty shows "Choose your area."); date from today to +14 days via the horizontal date strip (never shifted through UTC); slot from three chips; notes ≤ 300; 1–8 unique items, each 100–500,000 g.
- Saved-address chips fill address and area in one tap (§10.10).
- The `SummaryBlock` shows the line estimate and total labelled as an estimate.
- The submit button is disabled with a spinner while pending; a second tap cannot create a second booking.
- Server errors are mapped to focused guidance: `PRICE_MISSING` shows "Refresh rates and try again" with a refresh action; `INVALID_DATE`/`INVALID_SLOT` focus the picker; `INVALID_QUANTITY` focuses the first invalid weight; `FORBIDDEN` means the caller is not an active customer.

**Server logic (`create_booking`, migration `0009`; area widened to 2–64 in `0016`)**

1. `auth.uid()` must belong to an `active` customer, else `FORBIDDEN`.
2. Validate address, area, city, date (`today .. today + 14`), slot, notes length and the JSON item array: 1–8 objects, unique material ids, integer grams in 100–500,000 (`INVALID_QUANTITY` / `INVALID_DATE` / `INVALID_SLOT`).
3. For every submitted material, read its current price from `material_current_prices`; any missing or inactive material raises `PRICE_MISSING` and nothing is written.
4. Insert the `bookings` row (status `requested`, `slip_no` from the column default using `slip_no_seq`, estimated total initially 0).
5. Insert `booking_items` rows with `price_per_kg_paisa` **snapshotted** from the current price and `estimated_grams`.
6. Compute the estimated total as the sum of `(estimated_grams * price_per_kg_paisa + 500) / 1000`, update the booking, and return the new booking id.

All steps are one transaction: a missing price or invalid item leaves no booking and no items. A trigger on insert writes the customer notification "Pickup requested".

**Result.** The app navigates to `/customer/pickups/<id>?created=1`, which shows the success banner "Pickup request sent — Track your pickup below. We will update this page as the kabariwala accepts and weighs your scrap." Home and Pickups immediately include the new booking because the relevant providers are invalidated and the booking Realtime stream emits.

**Edge cases:** empty items, duplicate material, more than 8 items, missing price for an inactive material, date in the past or beyond 14 days, slot tampering, address with only spaces, notes too long, offline attempt, double submit.

**Verification:** `request_screen_test.dart`, `request_form_controller_test.dart`; live E2E matrix (booking creation + snapshot check + `PRICE_MISSING` probe); screenshots `08-request-*.png` including 200% text scale.

---

### 10.7 Open Jobs and Atomic Accept

**Purpose.** Give approved collectors a queue of ready pickups in their city without exposing customer identity, and let exactly one of any number of concurrent collectors win a job.

**Privacy-safe read model.** The `bookings` table is not readable by a collector unless they are already the assigned collector (RLS `customer_id = uid OR collector_id = uid`). Open jobs are exposed only through two `SECURITY DEFINER` functions:

| Function | Output |
|---|---|
| `list_open_jobs()` | Rows where `status = 'requested'`, `collector_id is null`, `customer_id <> uid`, `city` = caller's city: `id, slip_no, area, city, pickup_date, slot, item_count, total_grams, estimated_total_paisa, created_at` |
| `get_open_job(p_booking_id)` | The same projection for one job as `jsonb`, or `null` if it is no longer open/available |

Both first verify the caller is a collector with `account_status = 'active'`, otherwise raising `COLLECTOR_NOT_ACTIVE`. The projection contains **no** `address_line`, `notes`, `customer_id`, customer name or phone. `0011_fix_list_open_jobs.sql` fixed a PL/pgSQL name collision where an `OUT` parameter `id` shadowed `profiles.id` inside the city check.

**Atomic accept.** `accept_booking(p_booking_id)` checks the active collector and then runs one conditional update:

```sql
update public.bookings
   set collector_id = auth.uid(), status = 'accepted', accepted_at = now()
 where id = p_booking_id
   and status = 'requested'
   and collector_id is null
returning id;
```

If no row is returned, it raises `BOOKING_ALREADY_TAKEN`. PostgreSQL row locking ensures only one concurrent transaction updates the row; the other blocks briefly and then finds the row no longer matches. The returned booking can never be self-owned because the job lists exclude the caller's own bookings and the function also rejects accepting one's own booking.

**UI consequences of winning/losing**

- Winner: the job moves to Active jobs; the full row (address, customer name and phone) becomes visible through RLS because the collector is now the counterpart; the customer sees "Kabariwala assigned" in realtime and a notification; the collector receives "Pickup accepted".
- Loser: the job detail switches to the taken state "This pickup is no longer available — Another kabariwala may have taken it." with a **Back to jobs** button, and the list refreshes. Even if the loser navigates back to the list without refreshing, the job's server state is `accepted`, so `list_open_jobs()` no longer returns it.

**Freshness.** The Jobs screen polls silently every 20 seconds and on app resume, and pull-to-refresh is available. Newly arrived job ids get a `NEW` badge. Because correctness is enforced at accept time, a slightly stale list can never award the job twice.

**Verification:** `jobs_screen_test.dart`, `job_detail_controller_test.dart`, `job_detail_test.dart`; the live concurrency race test (§12.7) produced exactly one winner (HTTP 204) and one `BOOKING_ALREADY_TAKEN` (HTTP 400); live E2E and RPC smoke suites cover `list_open_jobs`, `get_open_job` and accept.

---

### 10.8 Active Jobs, Trip Start and Weighing

**Purpose.** Let the assigned collector start the trip, record the real weight of every material, and receive the server-calculated final total.

**Client flow**

1. **Active jobs** lists the collector's own `accepted`, `in_progress` and `weighed` bookings with the next action chip and customer contact. Tapping opens the weigh screen.
2. **Trip.** On an `accepted` pickup the weigh screen shows the **Start trip** button. `start_booking` moves the row to `in_progress` and sets `started_at`; the customer notification "Trip started" is written by trigger; the progress indicator moves to step 2.
3. **Weigh.** For each booked item the collector sees the material name, locked unit price, estimated weight as a guide, and an editable `KgField` initialised to `actual_grams ?? estimated_grams`. The field accepts kilograms or grams (`showUnitToggle: true`), maximum 500 kg, presets `[0, 500, 1000, 5000, 10000]` grams, and helper text "Tap a preset or switch kg/g. Enter 0 if not handed over." A client guard refuses to submit unless a value exists for every item.
4. **Submit.** `submit_weights(id, items)` returns `int finalTotalPaisa`. The screen shows the recorded rows, the **SERVER-CALCULATED TOTAL / Final total**, and the waiting state "Waiting for the customer to confirm."
5. **Live completion.** The weigh screen watches the booking Realtime stream. If it observed the `weighed` state and later receives `completed`, it switches to the completion summary "Pickup completed — The customer confirmed the cash payment. This pickup is now in your earnings ledger." with "Back to active pickups". If the screen is opened directly on an already-completed booking, it simply shows the recorded state.

**Server logic (`submit_weights`, migration `0009`)**

- Caller must be an active collector (`COLLECTOR_NOT_ACTIVE`) and the assigned collector on an existing row (`NOT_PARTICIPANT`).
- Row is locked `for update`; status must be `in_progress` (`INVALID_STATE`).
- `p_items` must be a JSON **array** (not an object). Its material ids must equal exactly the booking's item set: no duplicates, no missing items, no extra items. Each `grams` must be a non-negative integer ≤ 500,000 (`INVALID_QUANTITY`).
- For each item: `actual_grams = grams`; `line_total_paisa = (grams * price_per_kg_paisa + 500) / 1000` using the **snapshot price stored on the item**, not today's price.
- Sum line totals → `final_total_paisa`; set `weighed_at = now()`, `status = 'weighed'`; return the total.
- Any client-sent total is ignored because none is read.

**Why zero is allowed.** A customer may list a material that turns out not to be handed over. Recording `0` keeps the item set intact, produces a zero line, and lets the customer see that the material was accounted for rather than silently dropped.

**Why this is tamper-resistant.** Even a modified client cannot change the unit price (snapshotted), cannot omit or add items (exact-set check), cannot submit a total (not a parameter), and cannot replay the call (state guard under row lock). The only freedom is the weight the collector actually observed.

**Verification:** `active_jobs_test.dart`, `weigh_test.dart`; live E2E and RPC smoke (exact-set rejection, negative/oversized grams, state replay); screenshots `15-weigh-accepted-*.png`, `16-weigh-input-*.png`, `17-weigh-200-*.png`, `18-active-jobs-*.png`, `19-weighed-*.png`, TalkBack captures `27-talkback-weigh*.png`.

---

### 10.9 Confirmation, Receipt and Earnings

**Customer confirmation.** When the booking is `weighed`, Booking detail shows the actual weights and the **Final (server-calculated)** total. The CTA "Confirm & record cash payment" opens the dialog "Confirm that you received Rs <total> in cash from <collector name>. This closes the pickup and unlocks your receipt." `confirm_booking(id)` locks the row, verifies the caller is the customer (`NOT_PARTICIPANT`), status is `weighed` with a non-null final total (`INVALID_STATE`), sets `completed` and `completed_at`, and inserts one `transactions` row with `amount_paisa = final_total_paisa`, `method = 'cash'`, `customer_id`, `collector_id` and the default `receipt_no` (`SKR-YYMMDD-####` from `receipt_no_seq`). The unique constraint on `transactions.booking_id` plus the state guard makes a second confirmation impossible. Triggers write "Pickup completed" to the customer and "Payment recorded" to the collector.

**Receipt.** The receipt screen is a read-only rendering of the transaction and its booking items: receipt number, slip number, amount, method `CASH`, paid date, pickup date/window, address, item lines with actual kg and line totals, and two statements of provenance: "Final amount was calculated by the server after weighing." and "Price locked at booking. Payment was cash on pickup." The customer can copy the receipt as plain text (clipboard), copy just the receipt number, or "Book again". Receipts are also reachable from notification rows (`booking_completed` → receipt) and from Earnings entries.

**Earnings.** `fetchMyEarnings()` reads the collector's own transactions (RLS `collector_id = uid`). `CollectorEarnings` groups entries by the local calendar day of `paid_at` and computes totals for today, this week, this month and all time from integer paisa. The screen offers period segments, slip search, summary cards, and a "View receipt" action per entry that opens the same receipt screen (accessible to both participants through RLS). An entry can only exist after a customer confirmation, so the ledger never shows expected or unconfirmed money.

**History.** Customer Pickups splits active vs completed/cancelled with slip search; collector Active lists ongoing jobs and Earnings holds all confirmed work. Cancellation (`cancel_booking`) is possible for the customer only while `requested` or `accepted`; it sets `cancelled` and `cancelled_at` and notifies both sides ("Pickup cancelled"). Completed and cancelled are terminal; there is no un-cancel, re-open or hard delete.

**Verification:** `booking_action_controller_test.dart`, `booking_detail_screen_test.dart`, `pickups_screen_test.dart`, `receipt` tests in `test/features/pickups/`, `earnings_test.dart`; live E2E loop with receipt `SKR-261221-0005` and server total 3,000 paisa; screenshots `10-pickups-*.png`, `11-booking-detail-*.png`, `20-earnings-*.png`, `22-receipt-*.png`, `23-booking-detail-completed-light.png`.

---

### 10.10 Realtime Updates, Activity Feed and Notifications

**Realtime publications**

| Table | Added in | Used by |
|---|---|---|
| `bookings` | `0008_realtime.sql` | Customer Booking detail (`watchBooking`), Pickups/Home refresh after actions, collector Active jobs and Weigh screens (completion flip) |
| `profiles` | `0012` | Pending approval screen (`watchMyProfile`) so approval flips the screen without manual refresh |
| `notifications` | `0013` | Activity feed and unread badge (`watchMyNotifications`) |

Streams respect RLS. If the Realtime socket drops, screens keep the last value and recover via pull-to-refresh, app resume, the reconnect signal, or the 20-second Jobs poll.

**Trigger-generated notifications.** Clients cannot insert notifications. Two trigger functions read the transition and insert rows for the relevant recipients:

| Event | Customer row (title, kind) | Collector row (title, kind) |
|---|---|---|
| Booking inserted | "Pickup requested" (`booking_requested`) | — |
| Status → `accepted` | "Kabariwala assigned" (`booking_accepted`) | "Pickup accepted" (`booking_accepted`) |
| Status → `in_progress` | "Trip started" (`booking_started`) | — |
| Status → `weighed` | "Weights recorded" (`booking_weighed`) | — |
| Status → `completed` | "Pickup completed" (`booking_completed`) | "Payment recorded" (`booking_completed`) |
| Status → `cancelled` | "Pickup cancelled" (`booking_cancelled`) | "Pickup cancelled" with body noting it was by the customer (`booking_cancelled`), only if assigned |
| `profiles.account_status` pending → active | — | "Kabariwala account approved" (`account_approved`) |
| pending → suspended | — | "Kabariwala application not approved" (`account_rejected`) |
| active → suspended | — | "Kabariwala account suspended" (`account_suspended`) |
| suspended → active | — | "Kabariwala account reactivated" (`account_reactivated`) |
| Account deletion requested | "Deletion request received" (`support_update`) | — |
| Admin moves support ticket to `resolved` | "Support request resolved" (`support_update`) with the subject and admin note when present | — |

Each trigger returns early when the tracked column is unchanged, so a single status transition creates exactly one notification per recipient. Bodies of account notifications include the admin's `status_reason` when one is stored.

**Activity feed.** `NotificationsController` combines the initial fetch with the realtime stream, computes unread count, and groups rows under **Today**, **Yesterday** and **Earlier** using local dates. "Mark all read" calls `mark_all_notifications_read()`; tapping a row calls `mark_notification_read(id)` and then navigates by role and kind:

- Collector + any booking kind → `/collector/active` (the active list shows the current next action).
- Customer + `booking_completed` → receipt `/customer/pickups/<id>/receipt`.
- Customer + any other booking kind → pickup detail `/customer/pickups/<id>`.
- No `booking_id` (account/support) → marks read, stays on Activity.

If marking read fails, the row still opens the destination (the error is swallowed for navigation but a "mark all" failure is shown as "Could not mark notifications as read.").

**Bell.** `NotificationBell` shows an icon with a numeral badge when unread > 0 and a merged semantic label "Activity, N unread". It appears on Customer Home and collector Jobs.

**Why only in-app.** Push notifications (FCM/APNs) require Google services configuration, tokens and a paid or external provider pipeline, which was out of scope. The alert switches in Profile are device-local preferences and the copy under them says push is not enabled. Honest labelling avoids the "I never got a notification" trap.

**Verification:** `test/features/notifications/activity_test.dart`; RPC smoke and DB checks for trigger output; live device observation of the realtime flip (`v1.0.0` pass, booking detail and pending screen); RLS and audit confirm `notifications` has no write grants.

---

### 10.11 Saved Addresses

**User capabilities.** A customer saves up to 10 labelled addresses (for example "Home", "Shop"), edits them, deletes them with a confirmation, and reuses one while requesting a pickup.

**Data and rules.** `saved_addresses` (migration `0013`) stores `customer_id`, `label` (trimmed 1–40, unique per customer), `address_line` (trimmed 10–160), `area` (trimmed 2–64 characters; widened from 40 in migration `0016`), `city` (default and trimmed "Islamabad"), timestamps. RLS lets a customer select only their own rows. Writes are RPC-only:

- `save_saved_address(label, address_line, area, city, address_id?)` — requires a customer profile (`FORBIDDEN`); validates lengths (`INVALID_QUANTITY`); rejects a duplicate label for another row of the same customer (`DUPLICATE_LABEL`); on insert enforces fewer than 10 existing rows (`ADDRESS_LIMIT`); on update requires the row to belong to the caller (`NOT_FOUND`); returns the row id.
- `delete_saved_address(address_id)` — deletes only a row owned by the caller (`NOT_FOUND` otherwise). This is the only `delete` statement executed on behalf of a client in the entire schema.

**UI.** `SavedAddressesScreen` lists cards with label, address, "area · city", edit and delete icon buttons with semantic labels, and an "Add address" primary button. The add/edit form is a themed bottom sheet with Label, Address, Area picker (`showAreaPicker`: 271 areas in six groups or typed "Other", 2–64 characters), read-only City, Save/Update and Cancel. `SavedAddressesController` invalidates its own provider after each write. In Request pickup, saved addresses appear as tappable chips ("Use Home: House 12, …") that fill address and area; the user can still edit the fields afterwards.

**Verification:** `test/features/addresses/saved_addresses_test.dart`; live RPC checks for limits, duplicates and foreign-row delete; security audit confirms RLS and no direct write grant.

---

### 10.12 Support and Account Deletion

**Support requests.** `support_requests` stores `user_id`, `category` (`account`, `pickup`, `payment`, `bug`, `other`), `subject` (trimmed 3–120), `message` (trimmed 10–1000), `status` (`open`, `in_review`, `resolved`, default `open`), `admin_note` (≤ 1000) and timestamps. RLS lets the owner read their own rows and admins read all rows; there are no client write grants.

- `create_support_request(category, subject, message)` — requires a profile (`FORBIDDEN`), validates category (`INVALID_CATEGORY`) and lengths (`INVALID_QUANTITY`), counts the caller's non-resolved requests and raises `TOO_MANY_REQUESTS` at 10, inserts the ticket and returns its id.
- Admin RPCs `admin_list_support_requests(p_status)` and `admin_update_support_request(p_request_id, p_status, p_admin_note)` exist and are covered by authorisation probes. **No admin UI** for support tickets ships in `v1.1.0`; admins use SQL/API for now (documented as a limitation and future work).

The Support screen lists "Your requests" with category, subject and a status chip (Open / In review / Resolved) and shows "Reply from support" when `admin_note` is present. Sending a request shows "Support request sent. We will reply in Activity."

**Account deletion workflow.** This is a request workflow, not an immediate delete:

1. The user opens Support → Account → "Request account deletion" and enters a reason of 10–1000 characters in the dialog. The copy states: "This does not delete your account immediately. Support will review the request and contact you."
2. `request_account_deletion(reason)` validates length (`INVALID_QUANTITY`), rejects a second request while one is pending (`ALREADY_REQUESTED`), sets `profiles.deletion_requested_at = now()`, inserts a `support_requests` row with category `account`, subject "Account deletion request" and the reason as message, inserts a `support_update` notification titled "Deletion request received", and returns the ticket id.
3. Profile shows a `DELETION PENDING` badge; Support shows the pending banner with the requested date, the explanation that support will contact the user before anything is removed, and "Cancel deletion request".
4. `cancel_account_deletion()` clears `deletion_requested_at`; the ticket history remains. The user is told "Deletion request cancelled." and can continue using the account.

**Verification:** `test/features/support/support_test.dart`; live RPC checks for validation, duplicate request rejection, cancel, and notification insertion; §12.8 probes for non-admin calls to admin support RPCs.

---

### 10.13 Onboarding, Settings and Preferences

**Onboarding.** On first launch (`settings.welcomeSeen == false`, stored in `SharedPreferences`) a signed-out visitor lands on Welcome. Choosing a role goes to `/signup?role=…`; "How it works" opens the role walkthrough; Help, Privacy and Terms are readable without an account. After the first successful sign-in to a role, the router redirects once to `/walkthrough?role=<role>`; completing or skipping marks `walkthroughSeenFor(isCollector)` so it never reappears. The two roles have independent seen flags.

**Settings model.** `AppSettings` (immutable) holds `themePreference` (`system`, `light`, `dark`), `welcomeSeen`, `walkthroughSeenCustomer`, `walkthroughSeenCollector`, and three alert booleans (`pickupUpdates`, `pickupReminders`, `priceAlerts`). `SharedPreferencesSettingsRepository` loads and saves it; corrupt or missing storage falls back to `AppSettings.fallback`. `SettingsController` is a `NotifierProvider` that updates state immediately and persists asynchronously; `main.dart` preloads settings before `runApp` so the first frame already uses the saved theme (no flash of the wrong theme).

**Profile integration.** Profile shows Appearance (System / Light / Dark) and three alert switches with helper text. The alert copy includes "Preferences are saved on this device; push notifications are not enabled in this version." Alert switches therefore affect only local preference storage in `v1.1.0`; they do not gate notification rows (which are in-app feed entries always available in Activity). This is stated in the UI and in §16.1 so it is not mistaken for push delivery.

**Verification:** `onboarding_test.dart`, `settings_test.dart`, routing tests for first-run redirect and `welcomeSeen`.

---

### 10.14 Offline Handling and Error Mapping

**Error mapping.** Every repository catches raw exceptions and funnels them through `mapError` in `lib/data/supabase/error_mapper.dart`:

- `PostgrestException`: structured `code` `23505` and `PGRST301` are used directly; otherwise the first token of `message` (how `raise exception 'CODE'` arrives) is the code. The code maps to a calm message and `isRetryable`.
- `AuthException`: `mapAuthError` maps known Supabase Auth codes, including wording that switches between link-first and OTP mode.
- `SocketException`, `TimeoutException`, client exceptions: network/timeout failures with retryable messages.
- Unknown errors: "Something went wrong. Please retry." in release (raw text is never shown).

`AppFailure(code, message, isRetryable)` is the only error type features see. `ErrorState` displays the message and shows a Retry button only when `isRetryable` is true.

**Connectivity awareness.** `mapError` reports every failure code to the `ConnectivityBus` singleton. A `NETWORK` or `TIMEOUT` code flips the bus offline; any other server response (even a business error) proves the connection is alive and flips it online. While offline, the `OfflineBanner` shows a live-region strip with a Retry action and runs a lightweight health ping (`GET ${SUPABASE_URL}/auth/v1/health`, 4 s connect timeout) on a timer with a "retrying" indicator. When the bus flips online it increments an `epoch`; `ReconnectSignal` notifies listeners and root data providers refetch.

**Behaviour by situation**

| Situation | Behaviour |
|---|---|
| Device offline at launch | Startup gate error or cached screen with `OfflineBanner`; reads fail with retryable errors |
| Offline while viewing loaded data | Loaded content stays visible; banner shows; pull-to-refresh fails without clearing data |
| Write attempted offline | Immediate mapped failure "Can't reach SmartKabari. Check your internet and retry."; form state preserved; **no queue** |
| Realtime socket drops | Last known values remain; refresh on pull, resume, reconnect or poll |
| Business error (race lost, invalid state) | Non-retryable, specific message and guidance (for example "Back to jobs") |
| Local storage failure | Settings fall back to defaults; estimate draft falls back to empty; writes continue without crashing |

**Why no offline queue.** Queuing writes would mean replaying booking creation, acceptance, weights or confirmations against a database whose state may have changed, producing confusing partial successes. For a cash transaction with money consequences, failing fast with a clear message is safer and simpler. This is a documented limitation with a future-work direction (draft queue only for non-financial forms).

**Verification:** `error_mapper_test.dart`, `auth_error_mapper_test.dart`, `login_error_feedback_test.dart`, widget tests for `ErrorState`/offline banner in `widgets_semantics_test.dart`; manual airplane-mode checks during the v1.0.0 device pass.

---

### 10.15 Accessibility and Inclusion

Accessibility is implemented through the shared design system and checked per screen.

| Area | Implementation | Where verified |
|---|---|---|
| Touch targets | `minimumSize` 48×48 dp on buttons, icon buttons, stamp chips, tab items, banner actions | `widgets_semantics_test.dart`; TalkBack captures |
| Semantic labels | Icon-only controls have labels (bell "Activity, N unread", password show/hide, copy, edit/delete address, remove material, back/close) | Widget tests assert semantics |
| Not colour alone | `StampChip` and `BookingTimeline` pair icon + text + colour; `StatusBanner` and `InfoNote` include icon and text | Screenshots in both themes |
| Live regions | `OfflineBanner`, `ErrorState`, status banners announce changes | `widgets_semantics_test.dart` |
| Form fields | Visible labels above every field; helper and error text programmatically associated; dropdowns and KgFields have semantics labels | Screen tests |
| Weigh progress | "Step N of 3: Trip / Weigh / Confirm" semantics | `weigh_test.dart` |
| 200% text scale | Flexible layouts (`Wrap`, `Flexible`), no fixed-height text containers, min text 12 sp; tested on request, weigh, earnings, profile and others | Widget tests + screenshot captures `08-request-200-*`, `17-weigh-200-*` |
| Reduced motion | `motionDuration(context, base)` returns zero when `MediaQuery.disableAnimationsOf(context)` | Shared widget code |
| Contrast | Light and dark palettes with tokens that meet 4.5:1 (text) and 3:1 (large text); ochre reserved for accents and `ochreInk` for small text | Token table §8.2; design review |
| TalkBack | Device pass on v1.0.0 screens with focus captures for Home, Booking detail, Jobs and Weigh | Screenshots `25-talkback-*.png` – `27-talkback-*.png` |

**Inclusion considerations.** The copy uses local terms (*kabariwala*, *pickup*, *slip*) and a plain register; money uses `Rs` and grouping; no feature requires reading English fluently at speed beyond short sentences (Urdu/RTL is explicitly future work). The collector role is designed for a phone held outdoors: large weights, high-contrast mono numerals, big preset buttons on the weigh screen, and phone/WhatsApp shortcuts after acceptance.

---

### 10.16 Feature Traceability Matrix

| Feature | FRs | Screens | Server objects | Automated tests |
|---|---|---|---|---|
| Sign-up / sign-in / verification / recovery | FR-01, 02, 03, 26, 31–33 | Login, Sign-up, Verify email, Forgot/Reset password, Startup gate | `auth.users`, `handle_new_user`, `profiles` | `auth_controller_test`, `auth_error_mapper_test`, `auth_screens_test`, `login_error_feedback_test`, `recovery_pkce_storage_test` |
| Account states & approval | FR-04, 27, 28, 34–36 | Pending, Suspended, Admin review | `profiles.account_status` + review columns, `admin_users`, `admin_audit_log`, `is_admin`, `admin_list_collectors`, `admin_review_collector`, `admin_list_audit` | `auth_screens_test`, `routing_test`, `admin_review_test`, 32/32 live probes |
| Catalogue & pricing | FR-06–08 | Home, Catalogue, Material detail | `materials` (78 across 10 categories from `0015`), `material_prices`, `material_current_prices` | `catalog_controller_test`, `catalog_screen_test`, `category_meta_test`, `material_detail_test` |
| Estimate | FR-09 | Estimate | local `Pricing`, `EstimateDraftStore` | `estimate_screen_test`, `formatting_test` |
| Pickup request | FR-10–12 | Request pickup | `create_booking`, `bookings`, `booking_items`, `slip_no_seq` | `request_screen_test`, `request_form_controller_test`, live E2E/RPC smoke |
| Open jobs & accept | FR-14–16 | Jobs, Job detail | `list_open_jobs`, `get_open_job`, `accept_booking` | `jobs_screen_test`, `job_detail_controller_test`, `job_detail_test`, race test |
| Active, trip, weigh | FR-17–19 | Active jobs, Weigh | `start_booking`, `submit_weights`, `bookings_notify*` | `active_jobs_test`, `weigh_test`, RPC smoke |
| Confirm, receipt, earnings | FR-20–23, 13, 24 | Booking detail, Receipt, Pickups, Earnings, Home | `confirm_booking`, `cancel_booking`, `transactions`, `receipt_no_seq`, RLS reads | `booking_action_controller_test`, `booking_detail_screen_test`, `pickups` tests, `earnings_test` |
| Notifications & realtime | FR-25, 37 | Activity + bell, Pending | `notifications`, `notify_booking_events`, `notify_account_status`, Realtime publications | `activity_test`, DB trigger checks |
| Saved addresses | FR-38 | Saved addresses, Request pickup | `saved_addresses`, `save_saved_address` (area 2–64 from `0016`), `delete_saved_address` | `saved_addresses_test`, `area_picker_test`, `validators_test`, live RPC checks |
| Profile & avatars | FR-05, 30 | Profile | `update_my_profile`, `set_my_avatar`, `clear_my_avatar` (`0014`), private `avatars` bucket | `profile_screen_test`, `avatar_test`, `theme_test`, `settings_test` |
| Support & deletion | FR-39, 40 | Support | `support_requests`, `create_support_request`, `request_account_deletion`, `cancel_account_deletion`, admin support RPCs | `support_test`, live RPC checks, probes |
| Onboarding & settings | FR-41–43, 45–47 | Welcome, Walkthrough, Profile, Help, Privacy, Terms | `SharedPreferences` only | `onboarding_test`, `settings_test`, `profile_screen_test`, `support_test` |
| Offline & error mapping | FR-44 | All | `error_mapper`, `ConnectivityBus`, `OfflineBanner` | `error_mapper_test`, `widgets_semantics_test` |
| Security & privacy | FR-29, NFR security | All | RLS policies, grants, Storage RLS on `avatars`, `security_audit.sql` (10 checks) | 9/9 live security audit at `v1.1.0` (before `0014`–`0016`), 51/51 E2E matrix, probes |

---

---

## 11. Implementation Details

This chapter describes how the code is organised and the concrete implementation choices that make the rules work. It follows the same layer order used in Chapter 6: domain, data, providers, controllers, core utilities, theme, widgets, platform integration and error handling, ending with a list of notable fixes made during the project.

### 11.1 Codebase Statistics

| Area | Files | Lines | Notes |
|---|---|---|---|
| `lib/` (all Dart) | 128 | ≈ 21,388 | Application source |
| `lib/core/widgets/widgets.dart` | 1 | 3,074 | ≈ 55 shared widget/helper declarations |
| `lib/features/` | 65 | largest files: Profile 896, Request 744, Weigh 601, Customer home 598, Admin review 573 | 18 feature folders |
| `lib/core/` (other than widgets) | 22 | ≈ 1,993 | Config (incl. the 271-area list), router, theme, formatting, validation, pricing, connectivity, auth storage; `offline_banner.dart` is 111 lines |
| `lib/domain/` | 25 | ≈ 928 | Enums, 12 models, 2 inputs, 10 repository interfaces |
| `lib/data/` | 13 | ≈ 1,099 | 9 Supabase repositories, mappers, error mapper, 2 local stores |
| `test/` (43 test files + fakes) | 44 | ≈ 10,730 | 332 passing tests; fakes file is 638 lines |
| `supabase/migrations/` | 16 SQL files | ≈ 2,327 | `0009` (543 lines) and `0013` (656 lines) are the largest; `0014`–`0016` were added by the redesign |
| `docs/screenshots/` | 58 PNG | — | v1.0.0 device pass |
| `.github/workflows/ci.yml` | 1 | 21 | format → analyze → test |

The figures describe `main` after the Kraft Ledger 2.0 redesign; at the `v1.1.0` tag `lib/` held 126 files (≈ 16,445 lines), the suite had 36 test files (≈ 8,443 lines) and there were 13 migrations (≈ 1,510 lines). The largest feature files show where most UI complexity sits: the shared profile/settings screen, the request form, the weigh screen, the customer home and the admin console.

### 11.2 Domain Layer

`lib/domain/` contains pure Dart with no Flutter or Supabase imports.

**Enumerations (`lib/domain/enums.dart`, 82 lines)**

| Enum | Values | Helpers |
|---|---|---|
| `UserRole` | `customer`, `collector` | `wire`, `fromWire` |
| `AccountStatus` | `pending`, `active`, `suspended` | `wire`, `fromWire` |
| `PickupSlot` | `morning`, `afternoon`, `evening` | `wire`, `label` ("Morning · 9 am–12 pm", "Afternoon · 12 pm–3 pm", "Evening · 3 pm–6 pm"), `shortLabel` ("Morning"), `fromWire`, `tryFromWire` |
| `BookingStatus` | `requested`, `accepted`, `inProgress`, `weighed`, `completed`, `cancelled` | `wire` (`in_progress`), `fromWire`, `label` ("Looking for a kabariwala", "Kabariwala assigned", "Trip started", "Weights recorded", "Completed", "Cancelled"), `isTerminal` |

**Models (`lib/domain/models/`, 12 files)**

`Profile` (48 lines) with `homeRoute` extension moved to `routes.dart`; `Material`; `Booking` (87) and `BookingItem`; `OpenJob`; `Receipt`; `CollectorEarnings` and `EarningsEntry`; `SavedAddress`; `AppNotification`; `SupportRequest`; `AdminCollector`, `AdminAuditEntry`, `AdminReviewAction`; `AppSettings` and `AppThemePreference`. Each model is a small immutable class with a `fromMap`/`fromRow` factory that tolerates nulls defensively and typed fields that use the domain enums rather than raw strings.

**Inputs (`lib/domain/inputs/`)** — `BookingItemInput(materialId, grams)` and `CreateBookingInput(addressLine, area, city, pickupDate, slot, notes, items)` carry only user intent; they have no price or total fields by design.

**Repository interfaces (`lib/domain/repositories/`, 10 files)** — `AuthRepository`, `ProfileRepository`, `CatalogRepository`, `CustomerBookingRepository`, `CollectorRepository`, `AdminRepository`, `NotificationRepository`, `SavedAddressRepository`, `SupportRepository`, `SettingsRepository`. Each is a small `abstract interface class` (5–31 lines). Features depend on these interfaces, never on concrete Supabase classes, which is what makes the hand-written fakes possible.

**Why no code generation.** Models are short and hand-written. This avoided `build_runner` conflicts across three parallel contributors, kept the repository free of generated files and made widget-test compilation fast.

### 11.3 Data Layer and Repositories

**Supabase repositories (`lib/data/supabase/`, 9 files)**

| Repository | Reads | Writes (RPC only) |
|---|---|---|
| `SupabaseAuthRepository` | `Supabase.instance.client.auth` session, `onAuthStateChange` streams | `signInWithPassword`, `signUp` (with `emailRedirectTo`, metadata), `verifyOTP`, `resend`, `resetPasswordForEmail`, `exchangeCodeForSession`/`verifyOTP` recovery, `updateUser(password)`, `signOut` |
| `SupabaseProfileRepository` | `.from('profiles').select(...).eq('id', uid).single()`; `watchMyProfile()` via `.stream(primaryKey: ['id']).eq('id', uid)` | `update_my_profile` |
| `SupabaseCatalogRepository` | `.from('material_current_prices').select(...).order('sort_order')`; optional Realtime refresh | — |
| `SupabaseCustomerBookingRepository` | `bookings` with embedded `booking_items` and material names, ordered by `created_at desc`; `transactions` by `booking_id` | `create_booking`, `cancel_booking`, `confirm_booking` |
| `SupabaseCollectorRepository` | `bookings` where `collector_id = uid` with items and counterpart profile; `transactions` where `collector_id = uid` | `list_open_jobs`, `get_open_job`, `accept_booking`, `start_booking`, `submit_weights` |
| `SupabaseAdminRepository` | via RPCs only | `is_admin`, `admin_list_collectors`, `admin_review_collector`, `admin_list_audit` |
| `SupabaseNotificationRepository` | `notifications` where `user_id = uid` ordered newest first; `.stream(primaryKey: ['id']).eq('user_id', uid)` | `mark_notification_read`, `mark_all_notifications_read` |
| `SupabaseSavedAddressRepository` | `saved_addresses` where `customer_id = uid` ordered by `created_at desc` | `save_saved_address`, `delete_saved_address` |
| `SupabaseSupportRepository` | `support_requests` where `user_id = uid` ordered newest first | `create_support_request`, `request_account_deletion`, `cancel_account_deletion` |

Common patterns across all nine:

- The constructor takes a `SupabaseClient`; no repository reads `Supabase.instance` itself, so tests can construct them with a mock if needed (widget tests use higher-level fakes instead).
- Reads use PostgREST `select` with explicit column lists or embedded relations. Writes call `.rpc('function_name', params: {...})` and cast the returned id/total.
- Parsing goes through `supabase_mappers.dart` helpers for dates, ints, nullable strings and nested row lists, so malformed or null optional fields degrade safely.
- Every method wraps its call in `try/catch` and rethrows `mapError(error)` so callers only see `AppFailure`.

There is no `.insert()`, `.update()` or `.delete()` call against any table anywhere in `lib/`. A grep for them before release was part of the checklist.

**Local stores (`lib/data/local/`, 2 files)**

- `SharedPreferencesSettingsRepository` (51 lines) implements `SettingsRepository`: it stores seven keys — `sk.theme`, `sk.welcome_seen`, `sk.walkthrough.customer`, `sk.walkthrough.collector`, `sk.notifications.booking_updates`, `sk.notifications.pickup_reminders`, `sk.notifications.price_alerts`. `load()` returns defaults for missing keys (theme system, onboarding unseen, booking updates on, pickup reminders on, price alerts off) and `AppSettings.fallback` if the platform call throws; `save()` is best effort and swallows storage errors after the in-memory state has already updated.
- `SharedPreferencesEstimateDraftStore` (65 lines) implements `EstimateDraftStore` (`load`, `save`, `clear`), serialising `BookingItemInput` as a JSON list under `sk.estimate.draft` and tolerating malformed entries by skipping them.

### 11.4 Dependency Injection and Providers

SmartKabari has no DI framework; Riverpod is the composition root.

**Startup order in `main.dart`**

1. `WidgetsFlutterBinding.ensureInitialized()`.
2. If `Env.isConfigured` is false (missing `SUPABASE_URL` or key from `--dart-define-from-file`), run `ConfigurationErrorApp` with the message "Configuration is missing. Run with --dart-define-from-file=config/dev.json." and stop.
3. `Supabase.initialize` with `AuthFlowType.pkce`, `detectSessionInUri: true`, `pkceAsyncStorage: RecoveryAwarePkceStorage()`.
4. Read `PasswordRecoverySignal.pending` into `initialRecovery`.
5. Preload settings and the estimate draft from `SharedPreferences` inside `try/catch` so local storage failure never blocks launch.
6. `runApp` with `ProviderScope(overrides: [...])`: override `passwordRecoveryActiveProvider` to `true` when `initialRecovery`, override `initialSettingsProvider` and `initialEstimateDraftProvider` with the preloaded values.

**Provider catalog (`lib/core/di/providers.dart`, 118 lines, plus feature providers)**

| Group | Providers |
|---|---|
| Infrastructure | `supabaseClientProvider`, `authRepositoryProvider`, `initialSettingsProvider`, `settingsControllerProvider`, `initialEstimateDraftProvider`, `estimateDraftStoreProvider`, `reconnectSignalProvider`, `reconnectSignalProvider` feeds root data providers |
| Repositories | `adminRepositoryProvider`, `catalogRepositoryProvider`, `customerBookingRepositoryProvider`, `collectorRepositoryProvider`, `profileRepositoryProvider`, `notificationRepositoryProvider`, `savedAddressRepositoryProvider`, `supportRepositoryProvider` |
| Session | `authControllerProvider` (`AsyncNotifierProvider<AuthController, Profile?>`), `currentProfileProvider`, `authSessionProvider` (`StreamProvider<String?>`), `emailOtpEnabledProvider` |
| Recovery | `passwordRecoveryActiveProvider` (`StateProvider<bool>`), `passwordRecoveryEventsProvider` (`StreamProvider<void>`) |
| Profile & admin | `adminStatusProvider` (`FutureProvider<bool>`, `.family` by user id or rebuilt on session change; fails closed to `false`), `myProfileStreamProvider` (`StreamProvider<Profile?>`) |
| Router | `appRouterProvider` (`Provider<GoRouter>` with `refreshListenable` on auth, profile, admin and settings) |
| Feature providers | `homeControllerProvider`, `catalogControllerProvider`, `estimateControllerProvider`, `requestFormControllerProvider`, `pickupsControllerProvider`, `bookingDetailProvider(id)`, `bookingActionControllerProvider`, `savedAddressesControllerProvider`, `profileEditControllerProvider`, `openJobsControllerProvider`, `jobDetailControllerProvider(id)`, `activeJobsControllerProvider`, `weighControllerProvider(id)`, `earningsControllerProvider`, `notificationsControllerProvider`, `notificationActionsProvider`, `supportControllerProvider`, `settingsControllerProvider` |

**Patterns**

- Screen-scoped async state uses `FutureProvider.autoDispose.family` or `AsyncNotifierProvider.autoDispose.family` keyed by id (booking, job, weigh), so leaving a screen releases its state.
- Action controllers are separate from read providers: a screen watches immutable state and calls methods on a notifier; on success the notifier invalidates the affected list providers (`pickups`, `home`, `openJobs`, `activeJobs`, `bookingDetail(id)`, `notifications`, `savedAddresses`). This is how Home and Pickups change immediately after a confirm or cancel without manual refresh calls in widgets.
- `appRouterProvider` watches `authSessionProvider`, `authControllerProvider`, `adminStatusProvider` and `settingsControllerProvider` to rebuild `refreshListenable`, so any change in session, profile status, admin flag or onboarding flags re-evaluates redirects.
- Tests override repository providers with fakes in a `ProviderScope`; no test needs a live Supabase client.

### 11.5 Application Controllers

Every feature with server interaction has an `application/` controller that depends only on repository interfaces and core utilities. Names and responsibilities:

| Controller | Key state and methods |
|---|---|
| `AuthController` | `build()` restores session + profile; `signIn` returns `AppFailure?`; `signUp` returns `SignUpResult`; `verifySignupOtp`, `resendSignupEmail`, `requestPasswordReset`, `verifyRecoveryOtp`, `updatePassword`, `cancelPasswordRecovery`, `signOut`, `refresh` |
| `HomeController` | Combines profile, active pickup, recent receipt and catalogue rows into one async state for Home |
| `CatalogController` | Holds materials, query, category and sort; derives the visible list; exposes the newest price timestamp |
| `EstimateController` | Holds `(materialId, kg)` lines with the 8-item cap; persists through `EstimateDraftStore`; computes line and total paisa with `Pricing` |
| `RequestFormController` | Address, area, city, date, slot, notes, items; loads saved addresses; submits `CreateBookingInput`; keeps field-level error mapping (`PRICE_MISSING`, `INVALID_DATE`, `INVALID_SLOT`, `INVALID_QUANTITY`) |
| `PickupsController` | Loads customer bookings with items and counterpart; segment and slip query are screen state |
| `BookingDetailProviders` / `BookingActionController` | `bookingDetailProvider(id)` streams the booking; action controller performs cancel and confirm, disables during pending, invalidates pickups/home/detail |
| `SavedAddressesController` | Load list; `save` (create or update); `delete`; invalidates list on success |
| `ProfileEditController` | Submits name/phone/area/city through `update_my_profile`; refreshes `currentProfileProvider` |
| `OpenJobsController` | Loads `listOpenJobs`; `silentRefresh` used by the 20-second poll, resume and pull-to-refresh |
| `JobDetailController(id)` | Loads `get_open_job`; `accept()` calls `accept_booking`; surfaces the taken state; invalidates open jobs, active jobs and home |
| `ActiveJobsController` | Loads own active jobs; `silentRefresh`; provides next-action labels from status |
| `WeighController(id)` | Loads assigned booking and items; streams the booking; `startTrip()`; `submitWeights(map)` returns the server total; `silentRefresh()` |
| `EarningsController` | Loads transactions; period filter and slip query; summary totals in integer paisa |
| `NotificationsController` / `NotificationActions` | Combines fetch + Realtime stream; unread count; grouping; `markRead`, `markAllRead` |
| `SupportController` | Fetches own tickets; `createSupportRequest`, `requestAccountDeletion`, `cancelAccountDeletion`; invalidates profile and list |
| `SettingsController` | `NotifierProvider<SettingsController, AppSettings>`; synchronous in-memory update + async save; handles `welcomeSeen`, per-role walkthrough flags, theme, alert switches |

Controllers are tested directly with fakes (`*_controller_test.dart`) and indirectly through widget tests of their screens.

### 11.6 Formatting, Validators and Pricing Code

**Money (`lib/core/formatting/money.dart`)** — `Money.format(int paisa)` returns `Rs 1,240` when `paisa % 100 == 0` and `Rs 1,240.50` otherwise, with comma grouping; `Money.formatPlain` strips the prefix for use inside sentences or inputs. All values are integer paisa.

**Weight (`lib/core/formatting/weight.dart`)** — `Weight.formatGrams(int grams)` produces `17 kg`, `9.6 kg`, `0.5 kg` (drops trailing zeros). `parseKg(String raw)` parses up to three decimal places and converts with `(kg * 1000).round()`; `parseGrams` supports the gram toggle. `formatGramsInput` renders an editable value without trailing noise.

**Dates (`lib/core/formatting/dates.dart`)** — `formatDate` (`d MMM y`), `formatDateTime` (`d MMM y, HH:mm`), `formatTime`, and `formatPickup(date, slot)` combining date with the slot's short label. Pickup dates are calendar dates: components are taken from local values rather than UTC conversions, and the date strip is built as `today.add(Duration(days: i))` for `i = 0..14`.

**Status copy (`lib/core/formatting/status_steps.dart`)** — `customerNextStep(status)`, `collectorNextStep(status)` and `bookingStatusLabel` provide one-sentence next-step guidance used on Pickups, Booking detail and Active jobs, keeping wording consistent between screens.

**Validators (`lib/core/validators/validators.dart`, 46 lines)** — phone regex `^(\+92|0)3\d{9}$`, email regex `^[^@\s]+@[^@\s]+\.[^@\s]+$`, `name` (trimmed 2–80), `address` (trimmed 10–160), `notes` (≤ 300), `grams` (100–500,000), `area` (2–64 characters, `maxAreaLength = 64`; `areaError` returns "Enter an area name (2–64 characters).") and form-field helpers `requiredText`, `email`, `password`. The same limits are enforced again by database constraints/functions.

**Areas (`lib/core/config/areas.dart`, 324 lines)** — 271 canonical Islamabad areas in six groups (Sectors F & E, Sectors G & H, Sectors I, D & C, Commercial & civic, Housing societies, Rural & suburban) held as `AreaEntry` values (name plus optional search keywords such as `dha1`, `phase1` and `dha phase 1` for the DHA phases). `Areas.groups` and `Areas.all` expose the list, `Areas.groupFor(name)` locates a saved area's group, and `Areas.search(query, {limit: 80})` matches name, keywords and normalised text.

**Pricing (`lib/core/pricing/estimate.dart`, 11 lines)** — `Pricing.lineTotalPaisa(int grams, int pricePerKgPaisa) => (grams * pricePerKgPaisa + 500) ~/ 1000`. Used by Estimate, Material detail examples and tests; SQL uses the identical formula.

### 11.7 Theme Implementation

`lib/core/theme/` has four files: `app_colors.dart` (268 lines), `app_typography.dart` (72), `app_tokens.dart` (46), `app_theme.dart` (276).

- **`KraftColors`** is a `ThemeExtension<KraftColors>` holding the light palette anchored to the logo (forest `#0B4A26`, leaf `#128309`, lime `#78CA10`, alongside paper, ink, ochre, kraft, rust and teal); `KraftColors.dark` holds the night equivalent with the same field names (`nightPrimary`, `nightLeaf`, `nightKraft`, tints and the lighter accents). Feature widgets resolve colours with `Theme.of(context).extension<KraftColors>() ?? KraftColors.light`, so no feature branches on brightness. `KraftColors.hardShadow` is a single `BoxShadow(Offset(2, 2), blur 0, forestDeep)` in light and empty in dark; `KraftColors.isDark` is derived from the paper luminance (`< 0.2`). `KraftColors.lerp` interpolates for theme animation.
- **`AppTokens`** holds spacing (4/8/12/16/24/32/48), radii (`radiusXs` 2, `radiusSm` 4, `radiusMd` 8, `radiusLg` 12), durations (`durationFast` 120 ms, `durationBase` 180 ms, `durationSlow` 240 ms) and the hard button shadow offset.
- **`AppTypography`** defines ten `TextStyle`s (display, h1, h2, title, body, bodyStrong, label, caption, moneyXl, money) with `FontFeature.tabularFigures()` on money, weights and labels so digits do not jitter.
- **`AppTheme.light` / `AppTheme.dark`** build `ThemeData` from `ColorScheme` values mapped from the tokens: `scaffoldBackgroundColor` paper/night, card/sheet/input fills (`paperRaised` / `nightRaised`), `appBarTheme` flat with no elevation, `inputDecorationTheme` with labelled borders and error colour rust/rustLight, `elevatedButtonTheme`/`outlinedButtonTheme`/`textButtonTheme` minimum size 48 and 4 px radius, `snackBarTheme` themed ink-on-paper, `bottomSheetTheme` top radius 12 and scrim, `dividerTheme` hairline rule, `progressIndicatorTheme` forest/nightPrimary, and `KraftColors` registered as the extension. Selected controls (segmented items, filter pills) use the forest/moss fill with `onForest` text. `themeModeFor(AppThemePreference)` maps the stored preference to `ThemeMode`. `test/core/theme_test.dart` asserts the palette values and the main contrast pairs in both themes.

### 11.8 Shared Widgets Implementation

`lib/core/widgets/widgets.dart` (3,074 lines, ≈ 55 declarations) plus `offline_banner.dart` (111 lines). Notable implementation details:

- **`PaperScaffold`** paints the paper background and a `CustomPainter` grain of low-opacity ink dots (opacity reduced in dark mode, and skipped in golden-free test contexts as configured). It composes `Scaffold` with optional `appBar`, `bottomNavigationBar`, floating action and maximum-width padding for tablets.
- **`PrimaryButton`** is a `StatefulWidget` that renders a 1 px ink border, forest/moss fill with `onForest` text, a `Transform.translate` of 2 px on press and `KraftColors.hardShadow` (the hard 2 px forest-deep shadow in light mode, absent in dark) that collapses while pressed, animated with `motionDuration(context, AppTokens.durationFast)`. While `loading` it shows an inline spinner, sets `onPressed: null` and keeps its size, which is the double-submit guard used by every form. Minimum height 48.
- **`StampChip`** rotates the chip by −2° with `Transform.rotate`, uses mono uppercase text, an icon and a colour per status (moss for completed, ochre for requested, teal for weighed, rust for cancelled, ink soft for in progress/accepted) and wraps everything in `Semantics` with the status label so screen readers read status as text. `StampChip.account` renders the profile account statuses as PENDING / ACTIVE / SUSPENDED and accepts a `compact` flag.
- **`WeighSlipCard` / `PerforatedDivider`** draw a dotted perforation line and a double rule above totals with a `CustomPainter`, giving the paper-slip look without image assets.
- **`BookingTimeline`** maps the six statuses to steps (requested → accepted → in progress → weighed → completed; cancelled shown as terminal) and marks the current step with icon + text, not only colour.
- **`KgField`** is a controlled text field that keeps an internal controller in sync with an integer gram value, supports kg/g unit toggle (`showUnitToggle`), preset chips (`presetsGrams`), min/max validation, a mono suffix and error text below. The weigh screen passes `minGrams: 0, maxGrams: 500000, presetsGrams: [0, 500, 1000, 5000, 10000]`.
- **`SlotPicker`** renders a horizontal date list of 15 days (today … +14) and three slot chips with labels from `PickupSlot.label`; height scales with text scaling.
- **`SegmentedControl<T>`** is a generic two-or-more choice control used for Pickups Active/Completed, earnings period, admin tabs and the profile Appearance switch; it supports a dense variant and a `semanticLabel`, draws the selected segment with the forest/moss fill and `onForest` text, and exposes the selected state via semantics.
- **`PageHeader`, `AppCard`, `SectionHeader`** frame screen titles, card groups and section headings; **`ActionGrid` / `ActionTile`** render equal-width quick-action tiles (Home uses a 2×3 grid); **`FilterChipRow`** scrolls filter chips horizontally.
- **`AreaDropdown` / `showAreaPicker` / `AreaPickerSheet`** provide the searchable area picker: group chips over the six area groups, 271 areas, and a typed "Other" entry validated to 2–64 characters. `showAreaPicker(context, initial: …, allowAll: true)` backs the collector Jobs filter and returns a name, `''` for All, or `null` when dismissed.
- **`ProfileAvatar`** shows a circular avatar from a signed URL (`Image.network`) with an initials fallback, an optional moss camera badge, an uploading spinner overlay and a semantics label.
- **`StatusBanner`** (tones info, success, warning, error) supports an optional title, icon and action label/callback; **`LedgerRow`** and **`MoneyText`** render label/value ledger lines and tabular money.
- **`BrandMark`** draws the bundled logo emblem, hero or wordmark from `assets/brand/` and carries the static tagline "Turn your waste into value".
- **`EmptyState` / `ErrorState` / `SkeletonBox`** implement the loading/empty/error vocabulary. Skeletons are static blocks (no looping shimmer). `ErrorState` shows Retry only if `failure.isRetryable`, uses `Semantics(liveRegion: true)` and never prints raw exception text.
- **`showLedgerSheet`, `showAppSnack`, `showConfirmDialog`** centralise bottom sheets, snackbars and confirm dialogs so feature code never constructs raw Material dialogs.
- **`OfflineBanner`** listens to `ConnectivityBus.offline`, marks itself `liveRegion: true`, shows a Retry action that calls `ping()`, and while offline schedules an 8-second periodic health ping with a "retrying" state; the Retry button enforces a 48 dp minimum.
- **`motionDuration(context, base)`** returns `Duration.zero` when `MediaQuery.disableAnimationsOf(context)` is true; every shared animated interaction calls it.

Feature widgets (`MaterialRow`, `CategoryChips`, `EstimateLineTile`, `MaterialPickerSheet`, `SummaryBlock`, `PickupCard`, `ItemLedger`, `JobCard`, `NextActionChip`, `WeightLine`, `NotificationBell`, `AdminEntryButton`, auth widgets) compose these shared pieces and carry feature-specific semantics labels. Shared catalogue metadata lives in `lib/features/catalog/presentation/widgets/category_meta.dart` (category options, labels, icons, safety notes and `curatedPriceStrip`) and is re-exported by `CategoryChips` and `MaterialRow`; profile-picture picking, size checking and upload state live in `lib/features/profile/application/avatar_controller.dart`.

### 11.9 Auth Deep-Link and Recovery Implementation

- **Manifest.** `MainActivity` is `singleTop` with `android:taskAffinity=""` and an intent filter for `android:scheme="smartkabari"` `android:host="auth-callback"` with actions `VIEW`, categories `DEFAULT` and `BROWSABLE`, so the confirmation and recovery links return to the existing app instance instead of opening a new task.
- **Constants.** `AuthConfig.scheme = 'smartkabari'`, `callbackHost = 'auth-callback'`, `emailRedirectTo = 'smartkabari://auth-callback'`, `emailOtpEnabled = bool.fromEnvironment('AUTH_EMAIL_OTP')` (default false).
- **PKCE exchange.** `Supabase.initialize(... detectSessionInUri: true, pkceAsyncStorage: RecoveryAwarePkceStorage())`. On Android, the confirmation link opens the app and the SDK exchanges the code for a session during initialization or on the auth event stream.
- **Recovery detection on cold start.** In GoTrue, `resetPasswordForEmail` stores the code verifier keyed with a `/passwordRecovery` suffix, while sign-up stores it without the suffix. `RecoveryAwarePkceStorage` extends `GotrueAsyncStorage` and intercepts the read of the stored `-code-verifier` value; if the value ends with `/passwordRecovery` it sets `PasswordRecoverySignal.pending = true` before the exchange completes. `main.dart` copies that flag into `passwordRecoveryActiveProvider` via a provider override so the first routed frame is already the recovery route.
- **Recovery on warm start.** `passwordRecoveryEventsProvider` maps the repository's `passwordRecoveryEvents` stream (from `onAuthStateChange` where event is `AuthChangeEvent.passwordRecovery`). `SmartKabariApp` listens with `ref.listen` and, on an event, sets `passwordRecoveryActiveProvider` true and calls `appRouterProvider.go(AppRoutes.resetPassword)`.
- **Routing gate.** `routeRedirect` returns `/reset-password` for any other path while `recoveryActive` is true. `ResetPasswordScreen` calls `cancelPasswordRecovery()` (sign out + clear flag) when the user chooses "Cancel and sign out", or clears the flag then stays signed in after `updatePassword`.
- **Error copy switch.** `mapAuthError` uses `AuthConfig.emailOtpEnabled` to choose link-first wording ("Your email isn't verified yet. Open the link in your inbox or resend the email.") or code wording ("…Enter the code from your inbox or resend the email."). `otp_expired` and `invalid_otp` switch the same way.
- **Cooldown.** The verify and forgot screens share a resend button widget in `auth_widgets.dart` that counts down 60 seconds and disables itself, independent of the server rate limit (whose failures are mapped separately).

### 11.10 Local Storage

All device-local state goes through `shared_preferences` behind the `SettingsRepository` and `EstimateDraftStore` interfaces, which keeps feature code free of the plugin.

| Data | Key | Used by |
|---|---|---|
| Theme preference | `sk.theme` | `SettingsController` → `MaterialApp.themeMode` |
| Welcome seen | `sk.welcome_seen` | Router `routeRedirect` |
| Customer walkthrough seen | `sk.walkthrough.customer` | Router per-role redirect |
| Collector walkthrough seen | `sk.walkthrough.collector` | Router per-role redirect |
| Booking update alert preference | `sk.notifications.booking_updates` | Profile switches (device-local only) |
| Pickup reminder alert preference | `sk.notifications.pickup_reminders` | Profile switches (device-local only) |
| Price alert preference | `sk.notifications.price_alerts` | Profile switches (device-local only) |
| Estimate draft | `sk.estimate.draft` (JSON list of `{materialId, grams}`) | `EstimateController` |

The Supabase session itself is persisted by `supabase_flutter` in its own storage (secure storage/SharedPreferences per SDK defaults); SmartKabari never stores passwords, tokens or profile data in its own keys. Sign-out clears the SDK session. Settings and drafts are per-device, not per-user, and the report says so; the UI labels alert switches as device preferences.

### 11.11 Platform Integration

| Concern | Implementation |
|---|---|
| Android application id | `com.smartkabari.mobile`, label `SmartKabari` |
| SDK levels | `minSdk 24`, `compileSdk 36`, `targetSdk 36` |
| Permissions | `android.permission.INTERNET` in the main manifest; the optional profile picture is chosen through `image_picker`'s system photo picker or camera intent, which requests no additional manifest permission |
| Activity | `MainActivity` singleTop, `configChanges` for orientation/keyboard/screen size/density/uiMode to avoid recreation, `windowSoftInputMode="adjustResize"` |
| Deep link | Intent filter for `smartkabari://auth-callback` |
| Launcher icon | Logo-derived adaptive icon (`mipmap-anydpi-v26/ic_launcher.xml`) with foreground PNGs in five densities, legacy PNGs in five densities, background `#033A1A` (forest deep) from `values/colors.xml`; all generated by `tools/generate_brand_assets.py` |
| Splash | Android 12+ splash themes (`values-v31/styles.xml`, `values-night-v31/styles.xml`) use `windowSplashScreenBackground` paper `#F5F1E7` (light) / night `#0E130F` (dark) with the logo icon; older Android uses `drawable*/launch_background.xml` with `ic_splash_logo` in five densities |
| External intents | `url_launcher` through `ContactLauncher` (`lib/core/platform/contact_launcher.dart`, 44 lines): `tel:` for Call, `https://wa.me/<number>?text=...` for WhatsApp; failures show a snackbar |
| Clipboard | Flutter `Clipboard` for slip number, receipt number and receipt text |
| Profile photos | `image_picker` 1.1.2 picks or captures one image (max 1024 px, quality 82, metadata off); the bytes are checked against 2 MB and uploaded to the private `avatars` bucket through `supabase_flutter` Storage; `set_my_avatar` stores the object key |
| Fonts and assets | Bundled under `assets/fonts/`, `assets/licenses/` and `assets/brand/` (logo emblem, full logo, 1024 px export); no runtime downloading |
| Signing | `android/app/build.gradle.kts` loads `android/key.properties` when present (git-ignored) and signs release builds; otherwise release falls back to debug signing with a warning. `android/key.properties.example` documents the keys |
| Orientation | Portrait is the primary target; layouts use scroll views and flexible widths and remain usable in landscape |
| Build entry | `--dart-define-from-file=config/dev.json` supplies `SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY`; optional `AUTH_EMAIL_OTP=true` |

No other plugins are bundled: no maps, file picker, analytics, crash reporting, push or payment SDK. `image_picker` is bundled solely for the optional profile picture; the camera intent is handled by the device's camera app and SmartKabari requests no camera permission.

### 11.12 Error Handling Implementation

The error path is deliberately narrow: **repository → `mapError` → `AppFailure` → controller/screen**.

1. `lib/core/error/app_failure.dart` (9 lines) defines `AppFailure(code, message, isRetryable)`.
2. `lib/data/supabase/error_mapper.dart` (147 lines):
   - `mapError(Object error)` calls the private `_mapError` and reports the resulting code to `ConnectivityBus.instance.reportFailure(code)`.
   - `PostgrestException`: if `code` is `23505` or `PGRST301`, that structured code is used; otherwise the first token of `message` (the SQL error code raised by `raise exception 'CODE'`) is the code. `_message(code)` maps each known business code to a calm sentence; unknown codes get the generic retry message for server errors or the raw-safe fallback.
   - `AuthException`: delegated to `mapAuthError` (exported for tests), which maps Supabase Auth error codes/messages, including `invalid_credentials`, `email_not_confirmed`, `user_already_exists`, `weak_password`, `same_password`, `user_not_found`, `otp_expired`, `invalid_otp`, rate limits, `email_limit` and `email_invalid`, switching wording by `AuthConfig.emailOtpEnabled`.
   - `SocketException`, `TimeoutException` and similar produce `code: 'NETWORK'` / `'TIMEOUT'` with `isRetryable: true` and the message "Can't reach SmartKabari. Check your internet and retry."
   - `AppFailure` is returned unchanged (idempotent mapping).
3. Controllers either return `AppFailure?` for form-level display (auth) or set `AsyncError(failure)`; screens render `ErrorState` for full-page failures, inline banners for form failures, and snackbars for action failures.
4. Retry is offered only when `failure.isRetryable`; business failures such as `BOOKING_ALREADY_TAKEN`, `INVALID_STATE`, `NOT_PARTICIPANT` are presented with a specific next step instead of a retry loop.

### 11.13 Notable Implementation Fixes

The project's history shows a fix-forward approach: merged migrations were never edited and problems were resolved in new migrations or code commits (the full decision log summary is in Appendix D).

| Issue found | Fix | Where |
|---|---|---|
| `list_open_jobs` failed for every collector because a PL/pgSQL `OUT` column named `id` shadowed `profiles.id`, making the city subquery ambiguous or wrong | Rewrote the function qualifying the profile row as `public.profiles p` | `0011_fix_list_open_jobs.sql` |
| Core functions needed stricter validation, row locks, participant checks and an open-job detail RPC after the first pass | Full hardening migration with state-machine checks, exact item-set validation, counterpart profile policy, spec-shaped view columns and sequences | `0009_part_a_hardening.sql` |
| `profiles` RLS showed only the owner, so customer and collector could not see each other's name/phone after acceptance | New policy: self, or counterpart in a booking with status `accepted`, `in_progress`, `weighed` or `completed` | `0009` |
| `phosphor_flutter` 2.1.0 stopped compiling on Flutter 3.50 (final `IconData`) | Replaced with Material vector icons, same sizes and semantics; recorded as a deviation | `91811b8` era and later screens; §16.2 |
| Login could not distinguish unverified email from wrong password | Mapped `email_not_confirmed` to a dedicated banner and navigation to `/verify-email?email=…`; added `login_error_feedback_test` | Part A / auth tests |
| Free-plan Supabase projects created after 3 June 2026 lock auth templates to link-only and deliver only to team addresses | Default flow changed to link-first with resend cooldown and "I've opened the link" re-check; optional code mode kept behind `AUTH_EMAIL_OTP` | `07b7925` |
| Recovery links opened on a cold start fired before the widget tree listened to auth events, so `/reset-password` never opened | `RecoveryAwarePkceStorage` detects the `/passwordRecovery` verifier suffix and sets `PasswordRecoverySignal.pending`; `main.dart` overrides the recovery flag for the first frame; `app.dart` handles warm links | `07b7925` |
| Rebuilding the whole app on every auth loading state unmounted the login form and lost typed input/errors | Startup gate shown only when `auth.isLoading && !auth.hasValue && !auth.hasError`; later loading states keep the router mounted | `app.dart` |
| Pending collectors had to sign out and in to notice approval | Added `profiles` Realtime (`myProfileStreamProvider`), pull-to-refresh, resume refresh, Refresh button and "last checked" time | `0012` + Phase 0 UI |
| Admin review risked duplicate audit rows or stale decisions on double tap | Row lock `for update`, transition check against current status, per-row pending lock in the UI, one audit insert per successful call | `0012` |
| Estimate work could be lost when leaving the screen | Device-local draft store and preload on launch; cleared only explicitly | Phases 0–6 pass (`0b50357`) |
| Pickup dates could shift by a day if converted through UTC | Calendar-date handling in the date strip and `create_booking` validation; tests in `formatting_test` / `validators_test` | Part A |
| Door for privilege escalation if `admin` were a profile role | Allowlist table `admin_users` with no write grants and `is_admin()` server checks; non-admin `/admin` redirects | `0012` |
| Hidden tooling leaking into release | `/dev/gallery` registered only in debug; placeholder screen unreferenced; secret scan and git-ignore checks before release | Part A / `07b7925` |
| Default Flutter launcher icon | Custom moss/paper "SK" adaptive icon generated and committed for all densities | `07b7925` |
| Debug-signed release builds | `key.properties` + keystore signing configuration, documented example file, git-ignored secrets, signed `v1.1.0` APK | `07b7925` |
| Profile pictures needed a safe storage model without exposing an unused bucket | Added migration `0014`: private `avatars` bucket (2 MB, jpeg/png/webp), owner-folder `storage.objects` policies, `avatar_path`/`avatar_updated_at`, and `set_my_avatar`/`clear_my_avatar` with prefix checks; client uploads then calls the RPC and rolls back the object on failure; display uses one-hour signed URLs | `0014_profile_avatars.sql`, `avatar_controller.dart` |
| The fixed 10-area dropdown and the 40-character area limit could not store real Islamabad addresses | Widened area to 2–64 in `profiles`, `bookings` and `saved_addresses` and recreated the three affected RPCs; replaced the dropdown with a searchable 271-area picker in six groups plus a typed "Other" entry | `0016_area_length.sql`, `areas.dart` |
| The catalogue had only eight materials in five categories | Migration `0015` widened `materials.category` to 10 categories and added 70 materials with reviewed seed prices, inserting a default price only when none exists | `0015_catalogue_expansion.sql`, `supabase/seed.sql` |
| DHA phases and sectors needed several search aliases (for example `dha1`, `phase1` and `dha phase 1`) that a plain area name cannot provide | Area data is stored as `AreaEntry` values with explicit `keywords` lists, matched by `Areas.search` alongside the name and normalised text | `lib/core/config/areas.dart` |
| The default release branding was not anchored to the product logo | Added `assets/brand/` exports, a logo-anchored forest/leaf/lime palette, logo-derived adaptive and legacy launcher icons, and Android 12+ splash themes, all regenerable from `tools/generate_brand_assets.py` | `tools/generate_brand_assets.py`, `android/app/src/main/res/**` |

---

## 12. Testing and Verification

### 12.1 Testing Strategy

SmartKabari uses a layered verification approach suited to a serverless architecture:

| Layer | Technique | What it proves |
|---|---|---|
| Pure logic | Unit tests for routing gate, formatting, validators, pricing, error mapping, PKCE storage detection | Rules behave as specified without any I/O |
| State | Controller tests with hand-written fake repositories (sign-in, accept race, weight submit, earnings grouping, notifications, admin review, support) | State machines, invalidation and failure paths |
| UI | Widget tests pumping real screens inside `ProviderScope` with fake repositories, at normal and large text scales, asserting labels, semantic labels and navigation | Screens render every state, copy matches rules, accessibility labels exist |
| Static quality | `dart format --set-exit-if-changed`, `flutter analyze` (zero issues), CI workflow | Consistency and absence of type/lint defects |
| Database security | `security_audit.sql` 10 checks (live run 9/9 before the tenth was added) | RLS enabled, grants minimal, functions hardened, avatar bucket private |
| Live API | RPC smoke suite (31 checks) and end-to-end matrix (51 checks) against the hosted project | Server functions, RLS isolation, business errors and the full loop work on real infrastructure |
| Concurrency | Parallel accept race against the live function | Exactly one winner |
| Authorisation | Admin probes (32 checks) with non-admin and admin sessions | Admin RPCs fail closed and only legal transitions succeed |
| Device | Manual pass on the `v1.0.0` release APK on an Android API 34 emulator against live Supabase: full loop, Realtime flip, 200% text, TalkBack, screenshots | Real Android behaviour, fonts, layout, accessibility and network |
| Build | Signed release APK built, hashed and smoke-inspected (`aapt`/`apksigner` data recorded) | Release artifact integrity |

There is no on-device automated E2E suite in the repository (no `integration_test` package) and no screenshot/golden tests; device verification was manual and visual evidence is stored as PNGs. This is stated as a gap with a manual checklist in §12.11.

**Live-evidence caveat.** The live layers in the table (security audit, RPC smoke, end-to-end matrix, concurrency race and admin probes) were executed against the hosted project in its `v1.1.0` state: migrations `0001`–`0013` applied and the eight-material seed. Migrations `0014`–`0016`, the expanded 78-material seed and the 10-check audit were applied/run on the live project by the operator on 23 December 2026 (operator-reported; output not archived). The live suites in this table have not been re-run against the expanded schema, so the avatar RPCs and bucket policies, the widened area limits and the expanded catalogue rest on the automated suite, static review and the operator run.

### 12.2 Automated Test Inventory

`flutter analyze` reports no issues and `dart format --output=none --set-exit-if-changed lib test` exits clean. The suite consists of **43 test files** plus the shared fakes file: 10 under `test/core/`, 32 under `test/features/` across 15 feature folders, and `test/brand_assets_test.dart` at the root. Per-file declared cases from the source:

| Folder | File | Declared cases | Lines |
|---|---|---:|---:|
| (root) | `brand_assets_test.dart` | 4 | 81 |
| core | `app_router_test.dart` | 11 | 337 |
| core | `area_picker_test.dart` | 4 | 216 |
| core | `areas_test.dart` | 10 | 96 |
| core | `error_mapper_test.dart` | 3 | 96 |
| core | `formatting_test.dart` | 9 | 109 |
| core | `recovery_pkce_storage_test.dart` | 3 | 61 |
| core | `routing_test.dart` | 17 | 386 |
| core | `theme_test.dart` | 5 | 97 |
| core | `validators_test.dart` | 8 | 78 |
| core | `widgets_semantics_test.dart` | 3 | 58 |
| addresses | `saved_addresses_test.dart` | 12 | 337 |
| admin | `admin_review_test.dart` | 4 | 227 |
| auth | `auth_controller_test.dart` | 12 | 231 |
| auth | `auth_error_mapper_test.dart` | 4 | 83 |
| auth | `auth_screens_test.dart` | 13 | 471 |
| auth | `login_error_feedback_test.dart` | 2 | 109 |
| auth | `session_isolation_test.dart` | 1 | 116 |
| booking | `booking_action_controller_test.dart` | 6 | 145 |
| booking | `booking_detail_screen_test.dart` | 11 | 324 |
| catalog | `catalog_controller_test.dart` | 3 | 78 |
| catalog | `catalog_screen_test.dart` | 7 | 312 |
| catalog | `category_meta_test.dart` | 5 | 114 |
| catalog | `material_detail_test.dart` | 9 | 295 |
| collector | `active_jobs_test.dart` | 7 | 194 |
| collector | `earnings_test.dart` | 10 | 325 |
| collector | `job_detail_controller_test.dart` | 2 | 85 |
| collector | `job_detail_test.dart` | 9 | 264 |
| collector | `jobs_screen_test.dart` | 9 | 338 |
| collector | `weigh_test.dart` | 15 | 508 |
| estimate | `estimate_screen_test.dart` | 4 | 188 |
| home | `home_screen_test.dart` | 6 | 202 |
| notifications | `activity_test.dart` | 12 | 364 |
| onboarding | `onboarding_test.dart` | 9 | 258 |
| pickups | `pickups_screen_test.dart` | 11 | 438 |
| pickups | `receipt_screen_test.dart` | 9 | 313 |
| profile | `avatar_test.dart` | 10 | 310 |
| profile | `profile_screen_test.dart` | 10 | 493 |
| request | `request_form_controller_test.dart` | 3 | 132 |
| request | `request_screen_test.dart` | 5 | 267 |
| settings | `settings_test.dart` | 18 | 470 |
| support | `help_legal_test.dart` | 4 | 113 |
| support | `support_test.dart` | 11 | 373 |

**Reported result: 332 tests pass across 43 test files** (`flutter test` on `main` after the redesign, `+332: All tests passed!`). Test code plus fakes totals approximately **10,730 lines**. At the `v1.1.0` tag the suite was 288 tests across 36 files (≈ 8,443 lines).

**What the suites cover, by theme**

- **Brand (1 file at the root):** `brand_assets_test.dart` checks the presence, decodability and expected square/portrait shapes of the `assets/brand/` exports, the Android launcher/splash resources and the `BrandMark`/tagline contract.
- **Core (`test/core/`, 10 files):** the route redirect matrix across all account states, recovery and admin cases (`routing_test`, `app_router_test`); money/weight/date formatting and pricing rounding (`formatting_test`); validators including area length (`validators_test`); error code mapping (`error_mapper_test`); PKCE recovery-suffix detection (`recovery_pkce_storage_test`); the 271-area data, group lookup and search (`areas_test`); the area picker sheet, group chips, manual Other validation and `allowAll` mode (`area_picker_test`); palette/contrast pairs and `hardShadow`/`isDark` in both themes (`theme_test`); shared widget semantics for buttons, stamps, fields and error states including 48 dp and live regions (`widgets_semantics_test`).
- **Auth (5 files):** controller session/status flows, auth error text for both link and OTP modes, screens at 200% text with validation and recovery states, login rate-limit/network feedback, cross-user session isolation of admin status and streams.
- **Catalogue/estimate/request/home (8 files):** controller filtering/sorting, empty/error/loading states, catalogue grouping and safety banner, category metadata/options/safety notes and `curatedPriceStrip` (`category_meta_test`), material detail not-found and examples, estimate draft behaviour and cap, request form validation (including area) and server error mapping, home summary/dual actions/rate sections.
- **Pickups/booking/receipt/profile (6 files):** ledger segments and slip search, booking detail states and confirm/cancel dialogs, receipt states and copy/Book again actions, profile validation, photo sheet, theme switching, alert switches, role-conditional tiles and admin entry visibility; `avatar_test.dart` covers the avatar controller (picker cancel, permission denial, size limit, upload/remove successes and failures) and the profile avatar/photo-sheet UI.
- **Collector (6 files):** jobs list filter/sort/empty/error, job detail accept dialog, taken state and controller behaviour, active jobs next-step chips, weigh steps (start trip, prefilled weights, exact-set guard, server total display, completed summary, 200% scale), earnings totals and grouping.
- **Notifications/onboarding/settings/addresses/admin/support (7 files):** activity grouping/mark-read/navigation per role, welcome/walkthrough gating and the branded Welcome screen, all 18 settings cases, saved-address CRUD states and area validation, admin queue tabs/actions/reason validation/non-admin fallback, Help & FAQ and legal screens (`help_legal_test`), support form/history/deletion request and cancel.

### 12.3 Test Doubles (Fakes)

`test/fakes/fake_repositories.dart` (638 lines) contains hand-written in-memory implementations of the repository interfaces (`FakeAuthRepository`, `FakeProfileRepository`, `FakeCatalogRepository`, `FakeCustomerBookingRepository`, `FakeCollectorRepository`, `FakeAdminRepository`, `FakeNotificationRepository`, `FakeSavedAddressRepository`, `FakeSupportRepository`, `FakeSettingsRepository`, and an in-memory `EstimateDraftStore`). They:

- hold mutable lists/maps of domain models so tests can seed materials, bookings in any state, jobs, transactions, notifications and tickets directly;
- record calls (for example submitted weights maps, accept attempts, reasons passed to admin review) for assertions;
- allow injecting `AppFailure` errors per method to exercise mapped error states and non-retryable error UI;
- simulate list changes between loads to test refresh/invalidation, and optionally emit on watch streams for Realtime-flip tests;
- let `FakeProfileRepository` return an avatar signed URL, accept or fail avatar upload/remove (updating the stored profile and recording `uploadAvatar` / `removeAvatar` calls) so avatar tests assert the real controller behaviour.

Because they implement the same interfaces the real repositories implement, a controller cannot tell the difference, which keeps tests honest about layering.

### 12.4 Static Analysis and Formatting

- `analysis_options.yaml` includes `package:flutter_lints/flutter.yaml` with no rules disabled that would hide defects.
- `flutter analyze` → **No issues found** (recorded after the final commit).
- `dart format --output=none --set-exit-if-changed lib test` → clean.
- CI (`.github/workflows/ci.yml`) runs on every pull request and push to `main` on `ubuntu-latest`: checkout, install Flutter stable with cache, `flutter pub get`, format check, `flutter analyze`, `flutter test`. The same three checks were run locally on Windows before release.

### 12.5 Database Security Audit

`supabase/tests/security_audit.sql` (105 lines) is a single SQL script run in the Supabase SQL editor after migrations. It returns check rows that must all pass. The script now has **10 checks** (updated for `0014`–`0016`). The recorded live run on 21 December 2026 passed **9/9** against migrations through `0013` and the eight-material seed (before `0014`–`0016` were applied); the 10-check script was run against the live project by the operator after applying them on 23 December 2026 (operator-reported; output not archived in the repository):

| # | Check | Expected |
|---|---|---|
| 1 | RLS enabled on every table in `public` | All 12 tables `rowsecurity = true` (9 base tables at v1.0; `admin_users`, `admin_audit_log`, `saved_addresses`, `notifications`, `support_requests` added in `0012`/`0013` are included in the dynamic check) |
| 2 | Table grants | No `INSERT`, `UPDATE`, `DELETE` privilege for `anon` or `authenticated` on any `public` table |
| 3 | Function grants | No `anon` execute privilege on `public` functions |
| 4 | Policy coverage | No RLS-enabled table lacks at least one policy |
| 5 | View safety | `material_current_prices` has `security_invoker = true` |
| 6 | Seed | 78 active materials and 78 with a current price (updated in `0015`; the live `v1.1.0` run checked 8) |
| 7 | Price range | Every `material_prices` row is between 100 and 100,000,000 paisa |
| 8 | Hardened functions | Every Phase 1–5 RPC plus `set_my_avatar` and `clear_my_avatar` is `SECURITY DEFINER`, has a fixed `search_path` and no `anon` execute grant |
| 9 | New tables | `saved_addresses`, `notifications` and `support_requests` have RLS enabled |
| 10 | Avatar bucket | Private `avatars` bucket exists (`public = false`, 2 MB limit, jpeg/png/webp) and its four `storage.objects` policies are present |

A related check performed during verification was a search of `lib/` for raw `.insert(`, `.update(`, `.delete(`, `Supabase.instance` outside the data/composition files and hardcoded secrets; it found none.

### 12.6 Live API Verification

Two scripted HTTP/SQL verification passes drove the live Supabase project (project `tvyfizasdwfexcgkixpd`, migrated through `0013`, seeded with the 8 materials) using the demo accounts:

| Suite | Result | What it exercises |
|---|---|---|
| RPC smoke | **31/31 pass** | Every RPC's happy path and principal error paths: `create_booking` (valid, invalid date/slot/quantity, missing price), `list_open_jobs`/`get_open_job` (active vs pending collector, own-booking exclusion, PII absence), `accept_booking` (success, replay `BOOKING_ALREADY_TAKEN`, pending `COLLECTOR_NOT_ACTIVE`), `start_booking`, `submit_weights` (server total, exact-set violations, range violations, replay), `confirm_booking` (success, replay, non-customer), `cancel_booking`, `update_my_profile`, admin RPCs, saved addresses, notifications, support and deletion |
| End-to-end matrix | **51/51 pass** | Full two-user journeys and isolation: sign-in as each demo user, cross-user read attempts returning empty/denied (customer B cannot read customer A's bookings, items, transactions, notifications or addresses), price snapshot unchanged after a rate insert, triggers producing the expected notification rows, Realtime publication probe, support/delete request lifecycle, admin decisions reflected in profile status |

These passes were run on 21 December 2026 against the live project at `v1.1.0` (migrations through `0013`, eight-material seed); the avatar, widened-area and expanded-catalogue paths added in `0014`–`0016` are not yet covered by them, even though those migrations, the expanded seed and the 10-check audit have since been applied/run on the live project by the operator (23 December 2026). The results are recorded in the project's verification records and summarised in the README. They are reproducible manually against the live project with the demo accounts; the test requests create real rows, which is why verification runs use dedicated probe bookings and clean them up afterwards.

### 12.7 Concurrency Test

To prove the atomic accept, two authenticated collector sessions were fired at the same open booking simultaneously:

- Exactly **one** request returned HTTP 204 (success) and one returned HTTP 400 with `BOOKING_ALREADY_TAKEN`.
- A follow-up query showed the booking had exactly **one** `collector_id` — the winner's.
- The loser's client path was additionally verified in widget/controller tests to show the taken state and return to Jobs.

This matches the SQL design: one conditional `UPDATE ... WHERE status = 'requested' AND collector_id IS NULL`, serialised by PostgreSQL row locking.

### 12.8 Admin Authorisation Probes

**32/32 probes pass** on the live project. They cover:

- `is_admin()` returns true only for the seeded owner and false for demo customer/collector accounts, and false for anonymous.
- Non-admin calls to `admin_list_collectors`, `admin_review_collector`, `admin_list_audit`, `admin_list_support_requests` and `admin_update_support_request` all fail with `FORBIDDEN`.
- Admin self-action is refused.
- Unknown actions return `INVALID_ACTION`; empty/short/long reasons return `INVALID_REASON`; illegal transitions (for example approving an already-active collector, suspending a pending one) return `INVALID_STATE`; missing ids return `NOT_FOUND`.
- A valid decision updates `account_status`, metadata and writes exactly one `admin_audit_log` row; replaying the same action fails as an invalid state and does not duplicate the audit row.
- Auditing visibility: `admin_audit_log` cannot be read by non-admins through PostgREST (RLS returns zero rows/denied).

### 12.9 Device-Level Verification (v1.0.0)

The `v1.0.0` release APK was installed on an **Android API 34 emulator** and driven against the live Supabase project. The evidence is the 58 PNGs in `docs/screenshots/` and the README evidence summary:

| Area | What was verified |
|---|---|
| Full loop | Customer and collector demo accounts walked the complete journey: estimate → request → open job → accept → start → weigh → confirm → receipt → earnings |
| Live receipt | One probe booking completed with receipt `SKR-261221-0005` and server `final_total_paisa = 3000` (Rs 30), consistent across customer receipt, booking detail and collector earnings |
| Realtime | Customer booking detail flipped from "Looking for a kabariwala" to "Kabariwala assigned" when the collector accepted in the other session; the waiting screens updated without manual refresh |
| Visual design | Light and dark captures of every customer and collector screen (login, home, catalogue, material detail, estimate, request, pickups, booking detail, profile, jobs, job detail, weigh states, active jobs, earnings, receipt) |
| Error and empty states | Mapped login error screenshot (`24-login-error-light.png`), weighed and completed booking detail states |
| Large text | 200% text scale captures for Request pickup and Weigh (`08-request-200-*`, `17-weigh-200-*`), including CTA visibility |
| Screen reader | TalkBack focus captures on Home, Booking detail, Jobs and Weigh (`25-talkback-*`, `26-talkback-*`, `27-talkback-*`) |
| Cleanup | Probe bookings were cancelled/left in documented state; the seeded demo accounts remain usable for demos |

Screens captured from `v1.0.0` predate the Phase 0–6 additions. New screens (Welcome, Walkthrough, Verify email, Forgot/Reset password, Activity, Saved addresses, Support, Help, Legal, Admin review) and the new Profile sections have automated tests and static review but **no device screenshots yet**. The post-`v1.1.0` Kraft Ledger 2.0 redesign (logo-anchored palette and widgets, 271-area picker, 78-material catalogue, profile pictures, launcher icon and splash) has likewise not been captured or walked through on a device; it is covered by the automated suite only.

### 12.10 v1.1.0 Release Build Verification

| Item | Value |
|---|---|
| Version in `pubspec.yaml` | `1.1.0+2` (versionName `1.1.0`, versionCode `2`) |
| Build command | `flutter build apk --release --dart-define-from-file=config/dev.json` |
| Output | `build/app/outputs/flutter-apk/app-release.apk`, published as `SmartKabari-v1.1.0.apk` |
| Size | 57,795,679 bytes (≈ 55.1 MiB) |
| SHA-256 | `E3E0F62F98A758BF5AF01FA871DBA6DFED164880296F53A1D4202FF20B56A65A` |
| Package | `com.smartkabari.mobile` |
| SDK | minSdk 24, targetSdk 36, compileSdk 36 |
| Signer | `CN=SmartKabari, OU=Mobile, O=SmartKabari, L=Islamabad, C=PK` |
| Signing certificate SHA-256 | `48b93f7ddf8b574cee04b6a7ffe5d0c7d06dfa2ac36c9e6e6df97d7035eaac97` |
| Source commit / tag | `07b7925` / `v1.1.0` on `main` |
| GitHub release | `SmartKabari v1.1.0`, marked **Latest**, with the APK attached |
| Pre-release checks on that commit | `dart format` clean; `flutter analyze` no issues; 288 tests pass; CI green on `main`; secret/credential scan clean; `config/dev.json`, `android/key.properties` and keystore not tracked |

The earlier `v1.0.0` APK was 55,777,067 bytes with SHA-256 `CDD87777ECE4247A41803447F695AEB8AE131D266D59FF0240F7C6C0AD95083B`.

**What is not yet verified for v1.1.0.** The new APK has not had a device-level walkthrough on an emulator or phone. All new screens are covered by widget tests and the code paths for new RPCs were verified live through the API suites, but visual layout, real keyboard behaviour, the link-first deep-link exchange on a real device, and the pending-approval Realtime flip with the new Realtime publication remain to be confirmed on a device. The checklist in §12.11 lists the exact steps.

### 12.11 Verification Gaps and Manual Checklist

**Known gaps**

1. No device-level pass of the `v1.1.0` APK or of the `v1.2.0` release (Kraft Ledger 2.0 redesign) yet (layout, deep links, keyboard, TalkBack on new screens, picker usability, avatar upload).
2. No screenshots for v1.1.0 or redesigned screens; Appendix E documents the v1.0.0 captures only.
3. No automated on-device E2E or golden tests in the repo; live verification is scripted outside the repo and summarised.
4. Supabase Dashboard follow-ups are not code and cannot be verified from Git: Redirect URL `smartkabari://auth-callback` and a non-localhost Site URL in Auth URL configuration; custom SMTP or Send Email hook for delivery to users outside the Supabase team; if custom SMTP is configured, optionally update templates with `{{ .Token }}` and build with `AUTH_EMAIL_OTP=true`.
5. In-app alert switches store preferences only; there is no push infrastructure to verify.
6. Admin support queue exists only as RPCs; no UI to verify.
7. Migrations `0014`–`0016`, the expanded 78-material seed and the 10-check audit were applied/run on the live project by the operator on 23 December 2026 (operator-reported; output not archived in the repository). The `v1.1.0` live API suites (RPC smoke, end-to-end matrix, admin probes) have not been re-run against the expanded schema.

**Manual checklist for the v1.2.0 device pass**

| Step | Expected result |
|---|---|
| Fresh install → launch | Welcome screen; no crash; theme follows system |
| Welcome → "I have scrap to sell" → sign up as a new email | Check-inbox screen with link-only copy; email arrives if address is a team address or SMTP is configured |
| Open confirmation link on the device | App returns to SmartKabari and lands on Customer home (or Pending for a kabariwala) |
| Tap "Resend email" twice | Button disabled with countdown; second tap impossible; after 60 s enabled again |
| Sign in with the new but unconfirmed email (second account) | Mapped "Your email isn't verified yet…" banner; navigates to Verify email |
| "Forgot password?" → send link → fully close app → open link | App cold-starts directly to "Choose a new password"; save → "Password updated. You are signed in."; Cancel and sign out → Login |
| Sign in as collector demo → Profile → Admin review (owner account) | Tabs Pending / Active / Suspended / Audit log; approve a pending test collector with a 3–20 character reason; row moves; audit row appears |
| Pending collector device stays on Pending screen during approval | Screen flips to Jobs within seconds without manual refresh; notification "Kabariwala account approved" in Activity |
| Customer home bell and Activity | Unread count matches rows; grouping Today/Yesterday/Earlier; tap on completed pickup opens receipt; tap on accepted opens pickup detail |
| Collector jobs list over 30 seconds with a new booking created elsewhere | New job appears via poll and shows NEW badge |
| Profile → Appearance → Dark | Immediate dark theme; persists after kill and relaunch; no light flash at launch |
| Profile → Saved addresses: add 10, try 11th; duplicate label | Address saved snackbars; `ADDRESS_LIMIT` message at 11th; `DUPLICATE_LABEL` message on duplicate |
| Request pickup → use saved address chip | Address and area filled; request completes with `?created=1` banner |
| Support → send request; request deletion; cancel | Ticket appears with Open chip; "Deletion requested" banner; Profile shows DELETION PENDING; cancel restores normal state |
| Airplane mode during any write | Offline banner appears; mapped network message; no queued write; data intact after reconnect |
| Welcome/Walkthrough at 200% text and TalkBack | Logo emblem, wordmark and tagline visible; no clipped CTAs; step semantics read correctly; Help/Privacy/Terms reachable signed out |
| Home | Six equal quick-action tiles (Book a pickup, Rates, Pickups, Saved addresses, Activity, Support); header avatar opens Profile; "What's your scrap worth?" card with Estimate value |
| Launcher icon and splash | Logo-derived adaptive/legacy icon and the Android 12+ splash (paper light, night dark) render; legacy launch background shows the splash logo |
| Profile → Change photo → Choose from gallery / Take photo | Photo sheet offers both; picking uploads, shows a spinner and the snackbar "Profile photo updated."; avatar renders from the signed URL; Remove photo confirms then restores initials |
| Profile → Change photo with an image over 2 MB | Message "Image is too large. Choose a photo under 2 MB."; existing avatar unchanged |
| Catalogue → select Battery category | Safety banner shows the battery handling note; 10 category chips scroll; grouped list with section headers when All is selected; search/sort flatten the list |
| Request pickup → Area → search "DHA", pick an area; then Other with 1 character and a 64-character name | Group chips filter the 271 areas; manual Other rejects under 2 characters with "Enter an area name (2–64 characters)."; valid name saves and appears in the booking and saved addresses |

### 12.12 How to Reproduce Verification

**Local (Windows or any Flutter host with Android tooling):**

```powershell
flutter pub get
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
```

**Database audit:** open the Supabase project SQL editor for `tvyfizasdwfexcgkixpd` and run `supabase/tests/security_audit.sql`; confirm that every returned check row passes.

**Live API checks:** use the demo customer, collector and second-customer accounts in a REST client or script against `https://tvyfizasdwfexcgkixpd.supabase.co` — sign in through `/auth/v1/token?grant_type=password`, then send `POST /rest/v1/rpc/<function>` with the access token and `apikey` header; run `GET /rest/v1/<table>?select=*` with another user's token to confirm RLS returns no foreign rows. For the race test, sign in two collectors and send `accept_booking` for the same fresh booking at the same time; expect one 204 and one 400 `BOOKING_ALREADY_TAKEN`.

**Release build:**

```powershell
flutter build apk --release --dart-define-from-file=config/dev.json
Get-FileHash build/app/outputs/flutter-apk/app-release.apk -Algorithm SHA256
```

Compare the hash with the GitHub release asset `SmartKabari-v1.1.0.apk` (a rebuilt APK will differ if signing configuration differs; the published hash is the one above).

**CI:** open the repository's **Actions** tab and inspect the latest `ci` run on `main`; it executes the same format, analyze and test commands in that order.

---

---

## 13. Project Work Division

SmartKabari was built by three students. The split was deliberately structural rather than chronological: one member owned the foundation and every shared contract, and the other two owned disjoint feature folders whose screens consumed those contracts. This chapter records who was responsible for what, how the work maps to screens and files, and which parts were shared.

### 13.1 Team and Roles

| Member | Roll No. | Class | Role on the project | Primary contribution |
|---|---|---|---|---|
| **Sajidullah Khan** | 4995 | FOC/BSCS/F23-B | Team Lead, product owner, architect, database owner, integrator, release manager | Flutter foundation, design system, Supabase schema and RPCs, authentication and routing, customer home, booking detail and confirmation, all integration work, Phases 0–6, releases `v0.1.0-foundation`, `v1.0.0`, `v1.1.0`, and the post-`v1.1.0` Kraft Ledger 2.0 redesign (palette and brand assets, profile pictures, catalogue expansion, area picker) |
| **Muhammad Nouman Rana** | 4968 | FOC/BSCS/F23-B | Part B owner — customer discovery, request and receipt | Catalogue, material detail, estimate, request pickup, pickups list, receipt, and the base Profile screen (edit form and shared layout) |
| **Hasnain Ahmed** | 4980 | FOC/BSCS/F23-B | Part C owner — collector workspace | Open jobs list, job detail and atomic accept, active jobs, weigh pickup, earnings, and the collector summary section of Profile |

The working model was set out in the master specification: Sajid was **product owner, architect, database owner, integrator and release manager**; Nouman and Hasnain owned **disjoint feature folders** and shipped reviewed pull requests into `main`. Only Sajid edited shared foundation files. Both feature owners consumed the shared contract — routes, model fields, repository interfaces and widget signatures created in the foundation milestone — without renaming or extending it.

### 13.2 Responsibility Matrix (RACI)

`R` = responsible, `A` = accountable, `C` = consulted, `I` = informed. This is the project's actual working agreement from the master specification.

| Workstream | Sajid | Nouman | Hasnain |
|---|---|---|---|
| Product scope, PRD, acceptance criteria | A/R | C | C |
| Architecture, routing, dependency injection, theme | A/R | I | I |
| Supabase schema, RPCs, RLS, seed data | A/R | I | I |
| Authentication, role gates, shells, Customer Home | A/R | I | I |
| Catalogue and estimate UI | A | R | I |
| Pickup request UI | A | R | I |
| Customer pickup history and receipt | A | R | I |
| Profile screen | A | R | I |
| Collector jobs and accept UI | A | I | R |
| Active jobs, weigh and earnings UI | A | I | R |
| Customer booking detail and confirmation | A/R | I | I |
| Integration, merge and release | A/R | I | I |
| Automated tests for own modules | A | R | R |
| Database and RLS verification | A/R | I | C |
| Demo script and viva preparation | A/R | C | C |

### 13.3 File Ownership

The ownership matrix was defined before implementation started, so every PR could be checked with `git diff --name-only` against `main`. The table lists the final ownership after Phases 0–6; the right-hand column notes where later phases extended an earlier owner's folder.

| Path | Owner | Notes |
|---|---|---|
| `pubspec.yaml`, `pubspec.lock`, `analysis_options.yaml`, `.gitignore`, `README.md`, `docs/**` | Sajid | Read-only for others |
| `android/**`, `assets/**`, `config/**`, `tools/**` | Sajid | Signing, manifest, fonts, logo-derived launcher icons and splash, `tools/generate_brand_assets.py` |
| `supabase/**` (migrations `0001`–`0016`, seed, audit SQL) | Sajid | Server contract and database |
| `.github/**` | Sajid | CI workflow |
| `lib/main.dart`, `lib/app.dart` | Sajid | Startup, deep-link recovery override, theme mode |
| `lib/core/**`, `lib/domain/**`, `lib/data/**` | Sajid | Router, theme, widgets, providers, models, repositories, error mapping |
| `lib/features/auth/**`, `shell/**`, `home/**`, `booking/**`, `gallery/**` | Sajid | Auth, shells, Customer Home, Booking detail, Dev Gallery |
| `lib/features/admin/**` | Sajid | Phase 0 |
| `lib/features/onboarding/**` | Sajid | Phase 4 |
| `lib/features/settings/**` | Sajid | Phase 4 |
| `lib/features/addresses/**` | Sajid | Phases 1–3 (migration `0013`) |
| `lib/features/notifications/**` | Sajid | Phases 1–3 (migration `0013`) |
| `lib/features/support/**` | Sajid | Phases 1–3 and 5 (support, Help & FAQ, legal pages) |
| `lib/features/shared/**` | Sajid | Unused placeholder scaffold |
| `lib/features/catalog/**`, `estimate/**`, `request/**`, `pickups/**` | Nouman | Part B screens; **Phases 0–6 changes and the post-`v1.1.0` redesign inside these folders were implemented and integrated by Sajid** (shared pickups widgets, `pickups` receipt copy/share and history search, saved-address reuse in `request`, material-detail guidance, catalogue restyle and `category_meta.dart`) |
| `lib/features/profile/**` | Nouman (base), Hasnain (collector summary), Sajid (Phases 4–5 and post-`v1.1.0` redesign) | The single shared Profile screen: Nouman built the identity card and edit form; Hasnain added the collector **Your record** section; Sajid added Appearance, Alerts, Activity/support/legal link tiles, the deletion-pending badge, and after `v1.1.0` the avatar/photo sheet, account-status card and `avatar_controller.dart`. See §13.7 for the breakdown |
| `lib/features/collector/**` | Hasnain | Part C screens; **Phases 0–6 extensions inside the folder were implemented and integrated by Sajid** (jobs `NEW` badge and sort, job-detail next-step note, weigh estimated-weight warning and step semantics, earnings summaries/filters/search/receipt links) |
| `test/core/**`, `test/brand_assets_test.dart` | Sajid | 10 core files plus the root brand-assets file |
| `test/features/auth/**`, `home/**`, `booking/**` | Sajid | 5 + 1 + 2 files |
| `test/features/admin/**`, `onboarding/**`, `settings/**`, `addresses/**`, `notifications/**`, `support/**` | Sajid | Phase 0–6 tests (11 files across these folders) |
| `test/features/catalog/**`, `estimate/**`, `request/**`, `pickups/**`, `profile/**` | Nouman | Part B tests; Phase 0–6 and redesigned additions in these folders (including `category_meta_test.dart` and `avatar_test.dart`) were written by Sajid |
| `test/features/collector/**` | Hasnain | Part C tests; Phase 0–6 additions written by Sajid |
| `test/fakes/fake_repositories.dart` | Sajid | Shared fakes implementing the repository contracts |

**Important attribution note.** Part B and Part C work refers to the original feature screens delivered through pull requests #1–#5. The subsequent Phase 0–6 enhancement programme and the free-plan authentication/release work were carried out by Sajidullah Khan as team lead (commit `0b50357` for Phases 0–6 and `07b7925` for the free-plan and release changes), even where the changed files live in folders originally owned by Nouman or Hasnain. The post-`v1.1.0` Kraft Ledger 2.0 redesign, migrations `0014`–`0016`, brand assets and the expanded test suite were likewise carried out by Sajidullah Khan. This report therefore credits Nouman and Hasnain only with the Part B and Part C contributions they actually delivered, and credits the phase and redesign work to Sajid.

### 13.4 Sajidullah Khan — Team Lead

**Scope.** Everything that the other two parts sit on, plus the customer-side completion of the loop, integration, hardening and release.

**Work packages delivered**

| Package | What it covered | Key outputs |
|---|---|---|
| Foundation (M0) | Repository scaffold, shared widget contracts, route constants, feature screen stubs, domain enums, models, inputs and repository interfaces | `lib/domain/**`, `lib/core/router/routes.dart`, `lib/features/*/presentation/*_screen.dart` stubs, `v0.1.0-foundation` |
| Data layer | Nine Supabase repositories, mappers, error mapper, local stores | `lib/data/supabase/**`, `lib/data/local/**` |
| Database | Migrations `0001`–`0008`, seed, RLS, grants, booking-flow functions, read models, Realtime for bookings, security audit | `supabase/migrations/0001`–`0008`, `supabase/seed.sql`, `supabase/tests/security_audit.sql` |
| Design system | Kraft Ledger tokens, light/dark themes, typography with bundled fonts, 37 shared widget declarations, Dev Gallery | `lib/core/theme/**`, `lib/core/widgets/**`, `lib/features/gallery/**` |
| Auth, routing and shells | Session restore, sign-in/up/out, role-gated redirects, pending/suspended states, customer and collector shells, startup gate | `lib/features/auth/**`, `lib/features/shell/**`, `lib/core/router/app_router.dart`, `lib/core/di/providers.dart` |
| Customer Home | Greeting, active pickup card, quick actions, reference rates, recent receipt, pull-to-refresh | `lib/features/home/**` |
| Booking detail and confirmation | Realtime booking stream, timeline, item ledger, counterpart contact, cancel and confirm dialogs, receipt link | `lib/features/booking/**` |
| Database hardening | Migration `0009`: state-machine guards, row locks, exact item-set checks, profile counterpart policy, spec-shaped view, sequences, open-job detail RPC | `0009_part_a_hardening.sql` |
| Integration (A7) | Fix passes across the codebase, booking-flow and race verification, a11y checks, device pass, screenshots, `v1.0.0` release | Commits `c03431e` … `719287d`, 58 screenshots, `v1.0.0` tag and GitHub release |
| Phase 0 | Admin allowlist, admin review console with audit log, pending approval auto-refresh, profile Realtime | `0012_admin_review_and_verification.sql`, `lib/features/admin/**`, admin tests |
| Phases 1–3 | Saved addresses, in-app notifications with triggers and Realtime, support requests and account-deletion workflow | `0013_platform_enablers.sql`, `lib/features/addresses/**`, `notifications/**`, `support/**`, tests |
| Phase 4 | Welcome and role walkthroughs, theme and alert settings, Activity centre and bell, offline banner/reconnect bus, receipt copy/share, collector sort and NEW badge, earnings summaries, profile links and stats, accessibility polish | Onboarding, settings, connectivity, and extensions across customer/collector/shared screens |
| Phases 5–6 | Help & FAQ, privacy/terms, optional-extras deferral, test expansion, dependency/file audit, release `v1.1.0+2` | `help_screen.dart`, CI, 36 test files, `v1.1.0` tag and GitHub release |
| Free-plan auth and release prep | Link-first confirmation and recovery, `RecoveryAwarePkceStorage`, `AUTH_EMAIL_OTP` flag, branded launcher icons, release signing configuration, `07b7925` | `verify_email_screen.dart`, `forgot_password_screen.dart`, `recovery_pkce_storage.dart`, `android/**`, `v1.1.0` |
| Kraft Ledger 2.0 redesign (post-`v1.1.0`) | Logo-anchored forest/leaf/lime palette, refreshed shared widgets (`PageHeader`, `AppCard`, `ActionGrid`, `ProfileAvatar`, `StatusBanner`, `SegmentedControl`), branded Welcome and restyled screens, logo-derived icons and Android 12+ splash, profile pictures (private `avatars` bucket, signed URLs, RPCs), 78-material catalogue in 10 categories, searchable 271-area picker with typed "Other", migrations `0014`–`0016`, 332-test suite | `lib/core/theme/**`, `lib/core/widgets/widgets.dart`, `lib/core/config/areas.dart`, `assets/brand/**`, `tools/generate_brand_assets.py`, `lib/features/profile/**`, `supabase/migrations/0014`–`0016`, `supabase/seed.sql`, `docs/UI_REDESIGN_PLAN.md` |

**Files most associated with this role:** `supabase/**`, `lib/core/**`, `lib/domain/**`, `lib/data/**`, `lib/main.dart`, `lib/app.dart`, `lib/features/{auth,shell,home,booking,admin,onboarding,settings,addresses,notifications,support,gallery}/**`, `test/core/**`.

### 13.5 Muhammad Nouman Rana

**Scope (Part B).** The customer's discovery and request journey: find a material and its rate, calculate an estimate, submit a pickup request, track the request in a ledger, read the receipt, and manage the profile.

**Delivered screens**

| Screen | Route | What Nouman built |
|---|---|---|
| Catalogue | `/customer/catalog` | Header with price age, search, category chips, sort menu, material rows with reference price tags, loading/empty/error states, pull-to-refresh |
| Material detail | `/customer/catalog/:materialId` | Accepted/not-accepted guidance per material, reference price and age, worked 1 kg and 10 kg examples, "Estimate with this" / "Add to estimate" actions, not-found state |
| Estimate | `/customer/estimate` | Line items with weight fields, add-material picker capped at 8, local line and total calculations using `Pricing`, estimate-only disclaimer, "Continue to request" hand-off |
| Request pickup | `/customer/request` | Address, area, city, date strip (today to +14 days), slot picker, notes, item lines, summary block, client validation, focused server-error guidance, `create_booking` call and navigation to the booking detail with `?created=1` |
| Pickups | `/customer/pickups` | Active/Completed segments, slip search, next-pickup line, pickup cards with status stamp and totals, empty/error states |
| Receipt | `/customer/pickups/:bookingId/receipt` | Receipt card built on `WeighSlipCard` with receipt number, slip, amount, CASH method, paid date, pickup details, item lines, provenance notes, and the copy/Book again/Done actions |
| Profile (base) | `/customer/profile`, `/collector/profile` | Identity block, initials stamp, role and status badges, edit form for name/phone/area/city, save flow with snackbar and validation, sign-out confirmation. Hasnain added the collector summary section; Sajid later added settings, link tiles and the deletion badge |

**Delivered code layers.** Controllers for catalogue, estimate, request form, pickups and profile editing; feature widgets `MaterialRow`, `CategoryChips`, `EstimateLineTile`, `MaterialPickerSheet`, `SummaryBlock`, `PickupCard`; draft hand-off through `state.extra`; tests for the Part B features.

**Pull requests merged**

| PR | Branch | Commit | Merged into `main` |
|---|---|---|---|
| #2 | `part-b/catalog-estimate` | `63454f9` — catalogue, material detail and estimate | `17a29d7` |
| #3 | `part-b/request-pickups` | `6d24d9c` — request pickup and pickups list | `f6f9651` |
| #4 | `part-b/receipt-profile` | `dd6e8d2` — receipt and profile | `4cf2b98` |

**Not attributed to this role:** the Phase 0–6 changes later made inside `catalog/`, `estimate/`, `request/`, `pickups/` and `profile/` (for example request-form saved-address reuse, receipt copy/share, pickups search, material-detail guidance, profile settings and link tiles). Those were implemented by Sajid as part of the phase commits and are listed under §13.4 and §13.7. The post-`v1.1.0` redesign of the catalogue, request, pickups, receipt, estimate and shared profile screens, and the catalogue expansion, were also implemented by Sajid.

### 13.6 Hasnain Ahmed

**Scope (Part C).** The collector (kabariwala) workspace: browse privacy-safe open jobs, accept a job atomically, start the trip, record actual weights, and review confirmed earnings.

**Delivered screens**

| Screen | Route | What Hasnain built |
|---|---|---|
| Jobs (open pickups) | `/collector/jobs` | Privacy-safe job cards from `list_open_jobs()` with area/city, date, slot, item count, total weight, estimated value; area filter and sort; loading/empty/error states; navigation to job detail |
| Job detail | `/collector/jobs/:bookingId` | Reduced-projection details from `get_open_job()`, "exact address and contact after accept" note, accept confirmation dialog, `accept_booking` call, taken state on `BOOKING_ALREADY_TAKEN` with "Back to jobs" |
| Active jobs | `/collector/active` | Assigned bookings list with status stamps, customer phone, estimate/final amount and next-action chips derived from status |
| Weigh pickup | `/collector/active/:bookingId` | Three-step Trip → Weigh → Confirm screen: start trip, editable weight line per material with kg/g toggle and presets, exact-item-set guard, server-returned final total, waiting state, live completion summary, error/state handling |
| Earnings | `/collector/earnings` | Transactions ledger grouped by day, period totals for today/week/month/all from integer paisa, slip search, receipt links, empty/error states |
| Profile — collector section | `/collector/profile` | The collector **Your record** summary section added on top of Nouman's base Profile screen: completed jobs count, total earnings, approval status, loading and failure states |

**Delivered code layers.** `OpenJobsController`, `JobDetailController`, `ActiveJobsController`, `WeighController`, `EarningsController`; widgets `JobCard`, `NextActionChip`, `WeightLine`; tests for the Part C features.

**Pull requests merged**

| PR | Branch | Commit | Merged into `main` |
|---|---|---|---|
| #1 | `part-c/jobs-accept` | `ceb499f` — open jobs and atomic accept | `f63f64f` |
| #5 | `part-c/weigh-earnings` | `f1bb61c` — active jobs, weighing and earnings | `7c6e8c0` |

**Not attributed to this role:** the Phase 0–6 extensions later made inside `collector/` (the jobs `NEW` badge, additional sorts, job-detail next-step note, weigh estimated-weight warning and step-progress semantics, earnings summary cards/period segments/day grouping and the richer Profile collector stats) were implemented by Sajid as part of the phase commits and are listed under §13.4 and §13.7. The post-`v1.1.0` redesign of the jobs, job detail, active jobs, weigh and earnings screens was also implemented by Sajid.

### 13.7 Contribution Summary by Feature and Screen

The table separates the **original feature owner** from the **Phase 0–6 owner** so the division is unambiguous. Where a cell says "Sajid (Phases 0–6)", the original screen credit remains with Nouman or Hasnain.

| Feature / Screen | Part owner (v1.0.0) | Phase 0–6 and v1.1.0 additions | Server objects |
|---|---|---|---|
| Foundation, router, DI, theme, shared widgets | Sajid | Sajid | — |
| Database migrations `0001`–`0008`, seed | Sajid | — | all base tables, RPCs, RLS |
| Database migrations `0009`–`0013` | Sajid | Sajid | hardening, catalogue alignment, `list_open_jobs` fix, admin review, platform enablers |
| Database migrations `0014`–`0016` (post-`v1.1.0`) | — | Sajid | profile avatars and private `avatars` bucket with `set_my_avatar`/`clear_my_avatar`, 78-material/10-category catalogue expansion, area length 2–64 with recreated `create_booking`, `update_my_profile` and `save_saved_address` |
| Welcome, Walkthrough, Startup gate | Sajid | Sajid (Phase 4) | `SharedPreferences` flags |
| Login, Sign-up, Pending, Suspended | Sajid | Sajid (Phase 4 / free-plan auth) — Verify email, Forgot/Reset password, link-first flow, recovery PKCE, pending auto-refresh, suspended reason | `handle_new_user`, `profiles` Realtime |
| Customer shell, Customer Home | Sajid | Sajid — bell, shortcuts, recent receipt, 200% checks | — |
| Catalogue, Material detail, Estimate | Nouman | Sajid — material-detail next-step guidance and non-retryable error handling; estimate draft persistence; post-`v1.1.0` catalogue restyle, `category_meta.dart` and 10-category/78-material expansion | `material_current_prices`, `0015`, `Pricing`, `EstimateDraftStore` |
| Request pickup | Nouman | Sajid — saved-address chips, prefilled items, field-focused error guidance | `create_booking`, `saved_addresses` |
| Pickups | Nouman | Sajid — slip search, next-pickup line, all-states coverage | RLS reads |
| Booking detail | Sajid | Sajid — status reasons, item ledger polish, completed state | `cancel_booking`, `confirm_booking`, Realtime |
| Receipt | Nouman | Sajid — copy receipt / Book again, receipt links from notifications and earnings | `transactions`, `receipt_no_seq` |
| Saved addresses | - | Sajid (Phases 1–3) | `saved_addresses`, `save_saved_address`, `delete_saved_address` |
| Profile — base | Nouman | Sajid (Phases 4–5 and post-`v1.1.0`) — Appearance, Alerts, Activity/support/legal links, deletion badge, admin entry, collector stats wiring; avatar/photo sheet and account-status card in the redesign | `update_my_profile`, settings store, `set_my_avatar`, `clear_my_avatar`, `avatars` bucket |
| Profile — collector summary | Hasnain | Sajid — Phase 4–5 statistics and deletion badge | own bookings/transactions |
| Collector shell | Sajid | Sajid | — |
| Jobs, Job detail | Hasnain | Sajid (Phase 4) — poll timer, `NEW` badge, sort options, next-step note | `list_open_jobs`, `get_open_job`, `accept_booking` |
| Active jobs | Hasnain | Sajid — next-action polish and Realtime refresh | — |
| Weigh pickup | Hasnain | Sajid (Phase 4) — presets, unit toggle, estimated-weight warning, step semantics, completion summary | `start_booking`, `submit_weights` |
| Earnings | Hasnain | Sajid (Phase 4) — summary cards, period segments, slip search, day grouping, receipt links | `transactions` |
| Activity & notifications, bell | - | Sajid (Phases 1–3) | `notifications`, triggers, `mark_notification_read`, `mark_all_notifications_read` |
| Support and account deletion | - | Sajid (Phases 1–3) | `support_requests`, `create_support_request`, `request_account_deletion`, `cancel_account_deletion` |
| Help & FAQ, Privacy, Terms | — | Sajid (Phase 5) | static content |
| Admin review console | — | Sajid (Phase 0) | `admin_users`, `admin_audit_log`, `is_admin`, `admin_list_collectors`, `admin_review_collector`, `admin_list_audit` |
| Offline banner, connectivity bus, reconnect refetch | — | Sajid (Phase 4, building on the earlier error mapper) | client only |
| Tests: `test/brand_assets_test.dart`, `test/core/**`, `test/features/{auth,home,booking,admin,onboarding,settings,addresses,notifications,support}/**` | Sajid | Sajid | — |
| Tests: `test/features/{catalog,estimate,request,pickups,profile}/**` | Nouman | Sajid — Phase 0–6 and redesign cases added in the same folders (incl. `category_meta_test.dart`, `avatar_test.dart`) | — |
| Tests: `test/features/collector/**` | Hasnain | Sajid — Phase 0–6 and redesign cases added in the same folder | — |
| Kraft Ledger 2.0 redesign: theme, shared widgets, brand assets, launcher icon/splash, screen restyling | — | Sajid (post-`v1.1.0`) | `lib/core/theme/**`, `widgets.dart`, `assets/brand/`, `tools/generate_brand_assets.py`, `android/app/src/main/res/**` |
| Fakes `test/fakes/fake_repositories.dart` | Sajid | Sajid | — |
| CI, release builds, tag, GitHub release, report | Sajid | Sajid | — |

**Approximate effort split.** Original Part B and Part C deliveries account for the 5 pull requests merged on 20 December 2026. Everything else — the foundation, database, customer home, booking detail, integration, all Phases 0–6, the free-plan authentication work, both releases and the post-`v1.1.0` Kraft Ledger 2.0 redesign — was delivered directly on `main` by the team lead, which is the large majority of the repository's commits and code lines. The exact line-level split is less meaningful than the ownership table because both feature owners built on top of shared widgets, providers and repositories that Sajid wrote; it is more accurate to say that every screen is a collaboration between the shared foundation and the feature owner.

### 13.8 Shared Responsibilities

Some responsibilities cannot be assigned to a single folder:

- **Contract discipline.** All three members were bound by the master specification's contracts. Nouman and Hasnain wrote only inside their owned folders and tests, and requested contract changes through the lead instead of editing shared files.
- **Pull-request review.** Sajid reviewed every PR against the ownership globs, contract stability, server-authority rules, error mapping, state coverage, design tokens, accessibility and CI status before merging.
- **Testing.** Each owner wrote tests for their own modules; Sajid wrote the shared fakes and the core/route/error/widget tests, and later expanded the suite; it stands at 332 tests across 43 files on `main` (288 across 36 files at the `v1.1.0` tag).
- **Verification.** Live verification (security audit, RPC smoke, E2E matrix, race test, admin probes) and release builds were run by Sajid. Demo accounts and the live Supabase project were used by all members for manual checks during their parts.
- **Demo and viva preparation.** The team lead prepared the ten-minute demo script and viva question list; Nouman and Hasnain were consulted and rehearsed their parts of the loop.
- **Documentation.** The master specification and part guides were authored and maintained by Sajid; this report was assembled from them and from the repository state.

---

## 14. Project Management and Git Workflow

### 14.1 Development Process

The project followed a documents-first, contract-first process over six working weeks plus buffer:

1. **Specification first.** The master specification defined the product, requirements, architecture, data model, API contracts, UI specification, collaboration rules, roadmap, testing strategy and operations before feature code was written.
2. **Part guides.** Each member received a focused guide — `01_PART_A_SAJIDULLAH.md`, `02_PART_B_NOUMAN.md`, `03_PART_C_HASNAIN.md` — listing their screens, the exact constructors and repository methods they could use, the tests they had to write, their PR plan and their Definition of Done.
3. **Foundations before features.** The lead completed M0 first: shared widgets, routes, screen contracts, domain interfaces, database migrations and a working CI. Only then did Part B and C start building against stable contracts.
4. **Parallel feature work.** Nouman and Hasnain worked in parallel branches on disjoint feature folders, rebased onto `main` before opening PRs, and never touched shared files.
5. **Review and integration.** Sajid reviewed each PR and squash-merged it. Integration work (A7) resolved contract gaps in shared code, ran the live verification suites and fixed defects found in the process.
6. **Enhancement phases.** After `v1.0.0`, the team lead ran Phases 0–6 in a single structured pass: admin review and verification first, then platform tables and RPCs, then product polish, then scope decisions, then release. Each phase added tests and updated the master specification's decision log.
7. **Release.** Final checks (format, analyze, tests, live API suites, secret scan, release build) preceded the tag and GitHub release.

The process was intentionally iterative within phases: when verification exposed a problem (for example a function name collision in `list_open_jobs` or a cold-start recovery gap), a fix-forward commit or new migration was added rather than rewriting merged history.

### 14.2 Branching and Pull Requests

- **`main`** was the protected branch: every change arrived through a reviewed pull request, and CI had to be green.
- **Sajid** worked on `main` or short-lived branches such as `part-a/foundation-fix` (still present locally and on the remote, pointing at the foundation-era docs commit) and delivered directly with focused conventional commits.
- **Nouman** used branches under `part-b/`: `part-b/catalog-estimate`, `part-b/request-pickups`, `part-b/receipt-profile`.
- **Hasnain** used branches under `part-c/`: `part-c/jobs-accept`, `part-c/weigh-earnings` (pushed from the `HasnainAhmed232` fork).

**Pull-request flow.** The contributing member forked or cloned the repository, added the upstream, branched from the latest `main`, changed only owned files, ran `dart format .`, `flutter analyze` and `flutter test`, wrote a conventional commit, rebased, pushed and opened a PR to `main`. The PR template required: part/module, what changed, contracts used, verification checkboxes, screens/states covered, known gaps and blockers. Sajid reviewed with the checklist in §14.5 and squash-merged. No contributor merged their own PR.

**Commit convention.** Types used in the history: `feat`, `fix`, `test`, `docs`, `refactor`, `chore`, `style`; scopes such as `part-a`, `part-b`, `part-c`, `db`, `auth`, `core`, `release`, `design`, `foundation`, `schema`, `data`, `config`, `docs`.

**Actual PRs merged**

| PR | From branch | Title | Commit | Merge commit |
|---|---|---|---|---|
| #1 | `HasnainAhmed232/part-c/jobs-accept` | Part C — open jobs and atomic accept | `ceb499f` | `f63f64f` |
| #2 | `Nouman11122/part-b/catalog-estimate` | Part B — catalogue, material detail and estimate | `63454f9` | `17a29d7` |
| #3 | `Nouman11122/part-b/request-pickups` | Part B — request pickup and pickups list | `6d24d9c` | `f6f9651` |
| #4 | `Nouman11122/part-b/receipt-profile` | Part B — receipt and profile | `dd6e8d2` | `4cf2b98` |
| #5 | `HasnainAhmed232/part-c/weigh-earnings` | Part C — active jobs, weighing and earnings | `f1bb61c` | `7c6e8c0` |

### 14.3 Commit History and Milestones

The repository history tells the story of the project in order. Representative commits (newest last in approach, shown here oldest first):

| Date | Commit | Author | Summary |
|---|---|---|---|
| foundation | `7fffb05` | Sajid | Scaffold app and core contracts |
| foundation | `7883fd6` | Sajid | Add Supabase schema and security migrations |
| foundation | `d594cd4` | Sajid | Correct atomic booking acceptance |
| foundation | `b048b52`, `a721006`, `d594cd4`-era | Sajid | Shared routes, screen contracts |
| foundation | `f705f11` | Sajid | Implement Supabase repositories |
| foundation | `ccc89af` | Sajid | Wire auth session, route guards, shells and providers |
| design | `91811b8` | Sajid | Apply Kraft Ledger tokens, widgets and gallery |
| Part A | `fffe44c`, `6041223` | Sajid | Customer Home; live booking detail, cancel and confirm |
| Part A | `ee5bf7f` | Sajid | Harden booking flow, profile access and read models |
| Part A | `697ed67`, `a54f322`, `d603a5a` | Sajid | Keep sign-in failures on the form; isolate auth behind repository; router/validator/formatting tests |
| Part A | `c03431e`, `3428aae`, `28732cb`, `d98134c`, `430c126`, `e5bc995`, `3ad41c5` | Sajid | Windows build fix, text-scaling fix, row locks, INTERNET permission, formatting, network error mapping, live catalogue alignment and `list_open_jobs` repair |
| M0 tag | `f1a9ea3` | Sajid | Docs: record deployed database, audit results, installed APK, screenshots — tagged `v0.1.0-foundation` |
| Part B/C PRs | `ceb499f`, `63454f9`, `6d24d9c`, `dd6e8d2`, `f1bb61c` | Hasnain / Nouman | Feature branches merged through PRs #1–#5 |
| v1.0.0 | `719287d` | Sajid | Complete A7 integration pass — tagged `v1.0.0` |
| Phases 0–6 | `0b50357` | Sajid | Complete phases 0–6: OTP/link auth foundations, admin review, notifications, addresses, support, polish, tests |
| v1.1.0 | `07b7925` | Sajid | Free-plan link-first auth, branded icons, release signing setup — tagged `v1.1.0` |
| redesign | `4d73fe8` | Sajid | Kraft Ledger 2.0 redesign: logo palette and brand assets, shared widget refresh, 271-area picker, 78-material catalogue, profile avatars, migrations `0014`–`0016` |

**Tags and releases**

| Tag | Commit | Meaning |
|---|---|---|
| `v0.1.0-foundation` | `f1a9ea3` | Foundation complete and first verified release APK deployed against the live project |
| `v1.0.0` | `719287d` | Complete two-role pickup loop, verified on an Android API 34 emulator, 58 screenshots |
| `v1.1.0` | `07b7925` | Phases 0–6 plus free-plan link-first auth, icons and release signing; GitHub release `SmartKabari v1.1.0` (Latest) with `SmartKabari-v1.1.0.apk` |

**Milestone achievement against the plan**

| Planned milestone | Planned exit criteria | Outcome |
|---|---|---|
| M0 Foundation | Builds, design system + gallery, domain contracts, migrations + seed + audit, auth + role gate, shells, placeholder routes, CI green | Achieved (`v0.1.0-foundation`) |
| M1 Customer discovery | Catalogue, material detail, estimate merged with prices from DB and tests | Achieved via PR #2 |
| M2 Request + jobs | Request creates booking; pickups list; open jobs; atomic accept | Achieved via PRs #3 and #1 |
| M3 Execution | Start, weigh, server total; customer detail, confirm, receipt link | Achieved via PR #5 and Sajid's booking detail |
| M4 Integration | Realtime, error mapping, RLS audit, race test, both themes, accessibility pass | Achieved in A7; re-verified for `v1.1.0` |
| M5 Demo polish | Bug bash, seeded demo data, screenshots, README, viva rehearsal | Achieved; 58 screenshots and README evidence |
| M6 Release | APK, final report, tag | `v1.0.0` released; then Phases 0–6 and `v1.1.0` released |

The planned intermediate tags `v0.3.0-flow`, `v0.8.0-rc` were not created; the team went from `v0.1.0-foundation` to `v1.0.0` after PR integration was verified end-to-end. This was a bookkeeping simplification, not a scope cut, and is recorded honestly here.

### 14.4 Continuous Integration

`.github/workflows/ci.yml` runs on `ubuntu-latest` for every pull request and every push to `main`:

1. Check out the repository.
2. Install Flutter stable with caching.
3. `flutter pub get`.
4. `dart format --output=none --set-exit-if-changed lib test`.
5. `flutter analyze`.
6. `flutter test`.

The same sequence was run locally on Windows before each release, plus the live database and API verification scripts. CI therefore enforces formatting, static analysis and the full test suite (332 tests across 43 files on `main`; 288 across 36 at the `v1.1.0` tag) on every change; it does not run the live Supabase scripts because those require project credentials, which are deliberately never stored in the repository.

### 14.5 Definition of Done and Review Checklist

**Definition of Done (used from the master specification and followed through Phases 0–6).** A task is done only when:

- behaviour matches the acceptance criteria / screen specification;
- `flutter analyze` reports zero issues and `flutter test` passes;
- loading, empty, error and success states exist;
- light and dark themes are verified;
- 48 dp targets and TalkBack/semantic labels are present;
- there is no hardcoded colour hex, no raw `ElevatedButton` and no `Navigator.push` in feature code;
- there are no direct table writes (`.insert/.update/.delete`) in `lib/`;
- the client never computes a stored money value;
- the PR template is complete, with screenshots where a device was available;
- docs are updated (only by the lead).

**Review checklist applied by the lead**

- Ownership respected (`git diff --name-only` shows only owned paths).
- Contracts unchanged: no renamed classes, fields, constructors or route constants.
- Reads go through repository interfaces; no `supabase_flutter` import inside feature folders.
- No client totals; server-returned values are displayed as returned.
- Error codes are mapped to specified messages, never raw exceptions.
- All states exist; empty copy is specific.
- Design tokens only; one primary CTA; no banned patterns.
- Accessibility checks done.
- Tests are meaningful, not snapshot-only.
- CI is green and the branch is rebased.

### 14.6 Conflict Prevention Rules

The project's conflict-avoidance rules were defined up front and held in practice:

1. **One folder, one owner.** No two people edited the same file in the same week for feature work.
2. **Contracts first.** Route names, screen class names, repository interfaces, model fields and widget signatures were fixed in the specification and created in M0. Part B and C filled screen bodies without renaming or changing constructors.
3. **No shared-code edits in feature PRs.** A PR touching `lib/core`, `lib/domain`, `lib/data`, `pubspec.yaml` or `supabase/` was to be split; if something was missing, the owner requested a contract change from the lead.
4. **No new dependencies.** Any needed package was proposed to the lead and added centrally.
5. **Rebase before PR.** Contributors rebased on upstream `main` and resolved conflicts only in owned files.
6. **Small PRs.** Around 400 changed lines excluding tests and formatting; one concern per PR.
7. **Import barrels.** Feature code imports `package:smartkabari/core/widgets/widgets.dart` and domain files, never deep paths into another feature.
8. **Formatting.** `dart format .` before commit; CI rejects unformatted code.
9. **No model/code generation.** Hand-written models removed the generated-file collision risk across three parallel contributors.
10. **Fix forward on migrations.** Merged migrations were never edited; changes became new numbered migrations (`0009`–`0013`).

The evidence that the rules worked is the history: five feature PRs from two external branches merged with linear merge commits and no conflict-resolution commits in the merged feature line. Phases 0–6 were done by a single owner, where the risk did not apply.

### 14.7 Risk Management

| Risk | Likelihood | Impact | Mitigation planned | What actually happened |
|---|---|---|---|---|
| Supabase free project pauses | Medium | Demo fails | Wake 1 h before; keep screenshots | Project remained available; screenshots kept in `docs/screenshots/` |
| Network failure during viva | Medium | Demo stalls | Offline screenshots, local DB dump, hotspot | Offline banner and mapped errors implemented; screenshots available |
| RLS misconfiguration exposes data | Medium | Security failure | Audit script plus cross-user checks | 9/9 security audit, 51/51 E2E isolation, 32/32 admin probes |
| Merge conflicts | Medium | Lost time | Ownership globs, small PRs, rebase daily | Five feature PRs merged cleanly |
| Scope creep | High | Nothing finished | Out-of-scope list and cut list | Core loop released in `v1.0.0`; later work was explicitly phased and optional extras deferred |
| Time-zone/date bugs | Low | Wrong slot | Calendar dates, no UTC conversion | Date handling tested; date strip and server validation use calendar dates |
| Font licensing | Low | Build issue | OFL fonts bundled with licences | Fraunces, Inter Tight, IBM Plex Mono bundled under `assets/fonts/` with licences |
| Two agents edit a shared file | Medium | Broken build | Ownership enforced in review | All shared edits went through the lead |
| Collector never approved | Low | Cannot demo | Approval SQL checked in M5 | Demo collector approved and active; admin console added in Phase 0 |
| Money rounding mismatch | Low | Wrong totals | Shared test vectors in SQL and Dart | Same half-up integer formula in SQL and `Pricing.lineTotalPaisa`, with tests |
| `phosphor_flutter` incompatibility | Not anticipated | Build blocker | — | Replaced with Material icons and logged as a deviation; fixed within the foundation window |
| Free-plan auth email restrictions | Not anticipated | New users cannot verify | — | Link-first flow, recovery deep link, resend cooldown and optional OTP mode; dashboard follow-up documented |
| No device available for `v1.1.0` | Realised late | New screens unverified visually | Widget tests and live API scripts | Documented gap with a manual checklist (§12.11) and operator follow-ups (§16.3) |

### 14.8 Key Engineering Decisions

The complete decision log is in Appendix D. The decisions that most shaped the project were:

- **New Flutter + Supabase repository** instead of continuing an earlier Kotlin project — matched the course stack and removed Firebase/Gradle baggage.
- **Core loop only for v1** — a complete, honest two-role loop was preferred over many half-features.
- **Integer paisa and integer grams** — eliminated floating-point money error and made SQL and Dart totals agree exactly.
- **Writes only through `SECURITY DEFINER` RPCs**, with no table write grants for clients — the server is the only source of truth.
- **No admin role in `profiles`; allowlist table plus admin RPCs** — removes a whole class of privilege-escalation bugs. This began as operator SQL and was later extended with a hidden, server-guarded review console (Phase 0).
- **No code generation** — avoided generated-file conflicts between three parallel contributors and kept builds fast.
- **Kraft Ledger design system** — a distinctive paper-ledger identity that was feasible to implement with Flutter primitives and custom painters.
- **Price snapshot on booking items** — existing bookings never change when reference rates change.
- **Link-first auth on the Supabase Free plan** — matches what the locked built-in mailer actually sends, with 6-digit code mode behind `AUTH_EMAIL_OTP` for projects with custom SMTP.
- **Phases 0–6 as a post-release enhancement programme** — each phase had to either keep the security model unchanged or strengthen it, and every phase added tests.

### 14.9 Phase Plan (Phases 0–6 and the redesign)

After `v1.0.0`, the team lead planned and executed seven phases on top of the released loop, and after `v1.1.0` a further redesign phase planned in `docs/UI_REDESIGN_PLAN.md`. Each phase ended with tests and, where relevant, a migration and specification update.

| Phase | Theme | Main deliverables | Server / migration | Tests added |
|---|---|---|---|---|
| **Phase 0** | Admin review and verification | `admin_users` allowlist, hidden `/admin` console with Pending/Active/Suspended/Audit tabs, approve/reject/suspend/reactivate with mandatory reason, row locks, audit log; pending approval screen refresh on pull/resume/Realtime; suspended reason display | `0012_admin_review_and_verification.sql` (`admin_users`, `admin_audit_log`, review metadata columns, `is_admin`, 3 admin RPCs, `profiles` in Realtime publication) | `admin_review_test.dart`; auth and routing tests extended |
| **Phases 1–3** | Platform enablers: saved addresses, notifications and Activity, support and account deletion | **Saved addresses:** list, add/edit/delete sheet, reuse chips on Request pickup. **Notifications:** in-app feed grouped Today/Yesterday/Earlier, bell with unread badge, mark one/all read, role-aware tap navigation. **Support:** form with category/subject/message, own-request history with status chips and admin reply, account-deletion request and cancel, deletion-pending status in Profile | `0013_platform_enablers.sql` — `saved_addresses` + save/delete RPCs; `notifications` + trigger functions for booking/account/support events + mark-read RPCs + Realtime publication; `support_requests` + support/deletion RPCs + admin list/update support RPCs; `profiles.deletion_requested_at`; owner-only RLS and RPC-only writes | `saved_addresses_test.dart`, `activity_test.dart`, `support_test.dart`; profile/routing updates |
| **Phase 4** | Onboarding, settings and product polish | Welcome, customer/collector walkthroughs, theme + local alert preferences, Activity tile and bell, offline banner and reconnect refresh, saved-address reuse, receipt copy/share, collector jobs sort + NEW badge, earnings summaries/filters/search/day grouping/receipt links, profile link tiles and collector stats, accessibility fixes (step semantics, live regions, retry only when retryable, 200% text tests) | Client-side plus schema fields used by the above | New onboarding and settings suites; extensions across screens |
| **Phase 5** | Scope decisions and deferred extras | Help & FAQ tailored to role, Privacy policy and Terms of Use reachable signed out; explicit decisions to defer weigh proof photos, ratings, phone-number OTP, push notifications and Urdu/RTL | Static content | Support/legal cases |
| **Phase 7 (redesign)** | Kraft Ledger 2.0 redesign and feature expansion (post-`v1.1.0`) | Logo-anchored forest/leaf/lime palette and refreshed shared widgets; logo emblem and branded Welcome; `PageHeader`/`AppCard`/`ActionGrid`/`StatusBanner`/`SegmentedControl`/`ProfileAvatar` applied across screens; profile pictures; 78-material catalogue in 10 categories; 271-area searchable picker with typed "Other"; logo-derived adaptive/legacy icons and Android 12+ splash; report and plan updated | `0014_profile_avatars.sql`, `0015_catalogue_expansion.sql`, `0016_area_length.sql`; `supabase/seed.sql` (78 materials); 10-check audit | `areas_test`, `area_picker_test`, `theme_test`, `brand_assets_test`, `category_meta_test`, `avatar_test`, `help_legal_test`; validator and redesign cases extended (43 files / 332 tests) |
| **Phase 6** | Verification and release | Format/analyze/test pass, live security audit 9/9, RPC smoke 31/31, E2E 51/51, race test, admin probes 32/32, debug and release APK builds; free-plan link-first auth rework, `RecoveryAwarePkceStorage`, branded launcher icons, release signing setup, version `1.1.0+2`, `v1.1.0` tag and GitHub release | `0009`–`0013` deployed live; no new migration in the release-prep commit | Final 36 files / 288 passing tests |

**Why this order.** Phase 0 closed the biggest product gap from `v1.0.0` (collectors could be approved only through SQL) using the existing security model. Migration `0013` then added all new client-visible tables in one reviewed migration so the security audit and live suites could be extended once. Phase 4 used those tables to make the daily experience complete. Phase 5 deliberately stopped adding features and documented what was deferred. Phase 6 proved the result and shipped it. The release commit `07b7925` on top of `0b50357` finalised authentication behaviour, branding and signing so that the published APK matched the Free-plan Supabase project and looked like a real product. The post-`v1.1.0` redesign phase (Phase 7 in `docs/UI_REDESIGN_PLAN.md`) followed on `main`; its three migrations and expanded seed are committed but still await operator application to the live project (§16.3).

---

---

## 15. Deployment, Build and Release

This chapter is the practical guide to running, configuring and releasing SmartKabari. It records what a new developer or examiner would need to reproduce the live environment and the published APK.

### 15.1 Prerequisites

| Requirement | Version / notes |
|---|---|
| Flutter SDK | Stable; the project was built and verified on **Flutter 3.50.2 / Dart 3.14.2** (Windows host) |
| Android toolchain | Android SDK with platform/build tools for compile SDK 36, Java 17+ as required by the installed Flutter version |
| Device or emulator | Android API 24 or newer (`minSdk 24`); the `v1.0.0` device pass used an API 34 x86_64 emulator |
| Supabase project | A Supabase project (Free plan is supported) with the publishable key |
| Git | For cloning and for the release/signing workflow |
| Optional | Supabase CLI (`supabase db push`) or the Supabase SQL editor for migrations |

No Node.js, Docker, Firebase or paid service is required to build or run the app.

### 15.2 Supabase Project Setup

1. Create a Supabase project (the live demonstration project is `tvyfizasdwfexcgkixpd`).
2. Apply the migrations in filename order using `supabase db push` or by pasting each file into the SQL editor:

   | Migration | Contents |
   |---|---|
   | `0001_extensions_and_enums.sql` | Extensions and enumerated types (role, account status, slot, booking status, transaction method, price, etc.) |
   | `0002_profiles_and_auth_trigger.sql` | `profiles` table, `handle_new_user` trigger on `auth.users` |
   | `0003_materials_and_prices.sql` | `materials`, append-only `material_prices`, initial catalogue |
   | `0004_bookings_and_transactions.sql` | `bookings`, `booking_items`, `transactions` and constraints |
   | `0005_functions_booking_flow.sql` | Initial booking-flow RPCs |
   | `0006_functions_read_models.sql` | Read models and views |
   | `0007_rls_and_grants.sql` | Row Level Security policies and SELECT-only table grants |
   | `0008_realtime.sql` | Adds `bookings` to the Realtime publication |
   | `0009_part_a_hardening.sql` | Hardened RPCs, row locks, sequences, open-job projection and detail, counterpart profile policy, view alignment |
   | `0010_catalogue_alignment.sql` | Aligns catalogue/seed details with the live reference list |
   | `0011_fix_list_open_jobs.sql` | Fixes the `list_open_jobs` name collision |
   | `0012_admin_review_and_verification.sql` | Admin allowlist, review metadata, audit log, admin RPCs, `profiles` Realtime |
   | `0013_platform_enablers.sql` | Saved addresses, notifications and triggers, support requests, deletion workflow, admin support RPCs, `notifications` Realtime |
   | `0014_profile_avatars.sql` | Profile-picture columns on `profiles`, private `avatars` bucket (2 MB, jpeg/png/webp), four `storage.objects` policies, `set_my_avatar` / `clear_my_avatar` |
   | `0015_catalogue_expansion.sql` | Widens `materials.category` to 10 categories and adds 70 materials with default prices where none exists |
   | `0016_area_length.sql` | Widens area to 2–64 and recreates `create_booking`, `update_my_profile` and `save_saved_address` |

3. Apply `supabase/seed.sql`. It publishes 78 active materials across 10 categories with their reference rates and adds the seed data needed for a demo. Materials added by `0015` receive a default price only when no price exists for them, so re-running never overwrites an operator's rate change.
4. Run `supabase/tests/security_audit.sql` in the SQL editor and confirm every check passes (the script now has 10 checks; the live project passed 9/9 at `v1.1.0`, before `0014`–`0016` were applied).
5. Optionally run `supabase/config.jsonc` with the Supabase CLI for local development.

**Seed result (live project at `v1.1.0`):** 8 active materials, all with current prices — newspaper 3000, cardboard 2200, PET 6000, hard plastic 3500, aluminium 32000, iron/steel 9000, glass 200, e-waste 15000 paisa/kg. The updated `seed.sql` and `0015` expand this to 78 materials across 10 categories (paper, plastic, metal, glass, e_waste, textile, rubber, battery, organic, construction) and must be applied to the live project before the expanded catalogue appears there. Pickup areas: the app's picker offers 271 Islamabad areas in six groups or a typed "Other" entry of 2–64 characters; the server stores the chosen text (2–64 characters) and does not restrict it to a list. Slots: morning 9 am–12 pm, afternoon 12–3 pm, evening 3–6 pm. City: Islamabad.

### 15.3 Local Configuration

The app reads only two values at build time: `SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY`. They are supplied through `--dart-define-from-file`:

1. Copy `config/dev.example.json` to `config/dev.json` (git-ignored).
2. Fill in the project URL and the **publishable (anon) key** — never the service-role key:

```json
{
  "SUPABASE_URL": "https://<project-ref>.supabase.co",
  "SUPABASE_PUBLISHABLE_KEY": "<publishable-key>"
}
```

3. Optional: add `"AUTH_EMAIL_OTP": true` only when the project has custom SMTP and the auth templates have been edited to include `{{ .Token }}`.

`config/dev.json`, `.env`, `android/key.properties`, `*.jks` and `*.keystore` are git-ignored and must never be committed. The app reports a configuration error screen if either value is missing rather than crashing.

### 15.4 Auth Dashboard Configuration

Supabase Auth settings matter as much as code for the authentication flow:

- **Email confirmation:** keep **Confirm email ON**. New users verify by opening the link (or entering the code in optional code mode).
- **URL configuration:** set **Site URL** to a real URL (not `http://localhost:3000`) and add `smartkabari://auth-callback` to **Redirect URLs**. Both confirmation and recovery links use this custom scheme so Android returns them to `MainActivity`.
- **Default (Free-plan) templates:** leave the built-in confirmation and recovery templates unchanged; they contain `{{ .ConfirmationURL }}`, which the link-first app handles. On projects created on or after 3 June 2026, the built-in mailer locks templates to this link-only form, and delivery is limited to project team addresses (maximum 2 emails per hour).
- **Real user delivery:** configure **custom SMTP** (Authentication → SMTP; free on the Free plan, raising the limit to about 30 emails/hour) or a Send Email hook. This also unlocks template editing.
- **Optional 6-digit code mode:** after adding `{{ .Token }}` to both templates, build with `--dart-define=AUTH_EMAIL_OTP=true` (or add `AUTH_EMAIL_OTP: true` to `config/dev.json`). Without the flag the app shows link-first copy and no code field.

**Current live-project status (honest):** the three demo accounts are confirmed; the app is link-first; the dashboard Redirect URL, non-localhost Site URL and SMTP steps for outside users remain an operator follow-up (§16.3).

### 15.5 Admin Allowlist Setup

There is no admin role and no client write path to admin tables. To make an account an operator, run SQL as the project owner:

```sql
insert into public.admin_users (user_id, note)
select id, 'Owner admin'
from auth.users
where email = '<operator-account-email>'
on conflict (user_id) do nothing;
```

After signing in, that user sees **Profile → Admin review** and can open `/admin`. Other users never see the entry; the route redirects non-admins; every admin RPC re-checks `public.is_admin()`.

### 15.6 Running the App

```bash
flutter pub get
flutter run --dart-define-from-file=config/dev.json
```

To build and run without a connected device for static checks, use `flutter analyze` and `flutter test`. New accounts are created in the app; collectors start as `pending` until approved in Admin review.

### 15.7 Release Signing

Release builds use the upload key when `android/key.properties` exists (git-ignored). If the file is absent, the Gradle configuration falls back to debug signing so local release testing still works.

Generate a key once and back it up securely:

```bash
keytool -genkeypair -v -keystore android/app/upload-keystore.jks ^
  -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

Copy `android/key.properties.example` to `android/key.properties` and fill in:

```properties
storePassword=<store-password>
keyPassword=<key-password>
keyAlias=upload
storeFile=app/upload-keystore.jks
```

`storeFile` is resolved relative to the `android/` directory. Keys, keystores and passwords are never committed. Losing the upload key prevents updating the app on Google Play, so it must be backed up outside the repository.

**Published `v1.1.0` signing facts:** signer `CN=SmartKabari, OU=Mobile, O=SmartKabari, L=Islamabad, C=PK`; certificate SHA-256 `48b93f7ddf8b574cee04b6a7ffe5d0c7d06dfa2ac36c9e6e6df97d7035eaac97`.

### 15.8 Building the Release APK

```powershell
flutter clean
flutter pub get
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
flutter build apk --release --dart-define-from-file=config/dev.json
Get-FileHash build/app/outputs/flutter-apk/app-release.apk -Algorithm SHA256
```

For Google Play, build an app bundle instead: `flutter build appbundle --release --dart-define-from-file=config/dev.json`.

The build embeds `com.smartkabari.mobile`, the `INTERNET` permission, the `smartkabari://auth-callback` intent filter and the branded launcher icons. `/dev/gallery` is compiled in only when `kDebugMode` is true, and `AUTH_EMAIL_OTP` defaults to false unless explicitly set.

### 15.9 Release Artifact - v1.2.0 (current)

| Field | Value |
|---|---|
| Version | `1.2.0+3` — versionName `1.2.0`, versionCode `3` |
| Tag / commit | `v1.2.0` on `main` (the release commit tagged `v1.2.0`) |
| Build host | Windows, Flutter 3.50.2 / Dart 3.14.2, no Android device attached |
| Output path in workspace | `build/app/outputs/flutter-apk/app-release.apk` |
| Published asset | `SmartKabari-v1.2.0.apk` on GitHub Releases |
| Size | 60,876,202 bytes (58.1 MiB) |
| SHA-256 | `41EADAACB50109674274FEC2A12A6135E0B572279C0B6B13B369E065E6704F7B` |
| Package | `com.smartkabari.mobile` |
| SDK | minSdk 24, targetSdk 36, compileSdk 36 |
| Launchable activity | `com.smartkabari.smartkabari.MainActivity` |
| Permissions | `android.permission.INTERNET` |
| Signer | `CN=SmartKabari, OU=Mobile, O=SmartKabari, L=Islamabad, C=PK` |
| Certificate SHA-256 | `48b93f7ddf8b574cee04b6a7ffe5d0c7d06dfa2ac36c9e6e6df97d7035eaac97` |
| Deep link | `smartkabari://auth-callback` |
| Contents | Kraft Ledger 2.0 redesign, profile pictures, 78-material / 10-category catalogue, 271-area picker (migrations `0014`–`0016`) |
| Pre-release checks on this commit | Format clean; `flutter analyze` no issues; 332 tests pass across 43 files; signed release build from `main` |
| Live project state | Migrations `0001`–`0016` and the 78-material seed applied; 10-check audit run on 23 December 2026 (operator-reported) |

**Device status:** the `v1.2.0` APK has **not** been installed on an emulator or phone yet; the manual on-device checklist is in §12.11.

#### Earlier artifact - v1.1.0

| Field | Value |
|---|---|
| Version | `1.1.0+2` — versionName `1.1.0`, versionCode `2` |
| Tag / commit | `v1.1.0` → `07b7925` on `main` |
| Build host | Windows, Flutter 3.50.2 / Dart 3.14.2, no Android device attached |
| Output path in workspace | `build/app/outputs/flutter-apk/app-release.apk` |
| Published asset | `SmartKabari-v1.1.0.apk` on GitHub Releases |
| Size | 57,795,679 bytes (≈ 55.1 MiB) |
| SHA-256 | `E3E0F62F98A758BF5AF01FA871DBA6DFED164880296F53A1D4202FF20B56A65A` |
| Package | `com.smartkabari.mobile` |
| SDK | minSdk 24, targetSdk 36, compileSdk 36 |
| Launchable activity | `com.smartkabari.smartkabari.MainActivity` |
| Permissions | `android.permission.INTERNET` |
| Signer | `CN=SmartKabari, OU=Mobile, O=SmartKabari, L=Islamabad, C=PK` |
| Certificate SHA-256 | `48b93f7ddf8b574cee04b6a7ffe5d0c7d06dfa2ac36c9e6e6df97d7035eaac97` |
| Deep link | `smartkabari://auth-callback` |
| Pre-release checks on this commit | Format clean; `flutter analyze` no issues; 288 tests pass across 36 files; secret scan clean; CI green; live audit 9/9, RPC smoke 31/31, E2E 51/51, race test, admin probes 32/32 |

**Device status:** the `v1.1.0` APK has **not** been installed on an emulator or phone yet. Verification for this version is automated tests plus live API/DB suites plus build inspection; the manual on-device checklist is in §12.11.

### 15.10 Earlier Release - v1.0.0

| Field | Value |
|---|---|
| Version | `1.0.0+1` — versionName `1.0.0`, versionCode `1` |
| Tag / commit | `v1.0.0` → `719287d` |
| Size | 55,777,067 bytes |
| SHA-256 | `CDD87777ECE4247A41803447F695AEB8AE131D266D59FF0240F7C6C0AD95083B` |
| Device verification | Installed and driven on an Android API 34 x86_64 emulator against the live project |
| Evidence | 58 screenshots in `docs/screenshots/`; live loop with receipt `SKR-261221-0005` and server total 3000 paisa; Realtime flip; 200% text scale; TalkBack pass |
| Release page | GitHub release `v1.0.0` |

The `v1.0.0` APK is the source of the visual evidence in Chapter 8 and Appendix E. It predates Phases 0–6, so screens added later are not shown in those screenshots.

### 15.11 GitHub Release

- Repository: `https://github.com/sajidullahkhan08/SmartKabari`
- Latest release: `https://github.com/sajidullahkhan08/SmartKabari/releases/tag/v1.2.0`, titled **SmartKabari v1.2.0**, marked **Latest**, with `SmartKabari-v1.2.0.apk` attached.
- Earlier tag/releases: `v1.1.0` (with `SmartKabari-v1.1.0.apk`) and `v1.0.0`.
- The default branch is `main`, protected by the CI workflow. Tags `v0.1.0-foundation`, `v1.0.0`, `v1.1.0` and `v1.2.0` exist on the remote; the local branch `part-a/foundation-fix` also exists on the remote at the foundation-era docs commit.

Release notes for `v1.1.0` summarise the auth changes, admin console, migration `0013`, customer/collector/shared additions, verification evidence and the two pending items (dashboard settings and the new-screen device pass) — see §13.4 and the master specification's release notes. Release notes for `v1.2.0` summarise the Kraft Ledger 2.0 redesign, profile pictures, the 78-material catalogue, the 271-area picker, migrations `0014`–`0016`, the 332-test suite, the operator-applied migrations and the APK facts.

### 15.12 Demo Accounts and Operator Tasks

**Demo accounts on the live project** (emails only; passwords are never committed to Git or printed in this report):

- `demo.customer@example.com` — active customer
- `demo.other@example.com` — second customer, used to prove cross-user isolation
- `demo.collector@example.com` — approved, active collector

The project owner account is seeded in `admin_users` for live Admin review; its personal email is intentionally omitted from this report.

**Routine operator tasks**

| Task | How |
|---|---|
| Change a reference rate | Insert a new `material_prices` row for the material (append-only). New bookings snapshot the new rate; existing bookings keep their snapshot |
| Approve or suspend a collector | Admin review console (preferred) or the equivalent admin RPC |
| Add or remove an admin | SQL on `admin_users` (no client write path) |
| Resolve a support ticket | `admin_update_support_request` RPC or SQL; no admin screen yet. Moving to `resolved` sends the user a notification |
| Act on an account-deletion request | Review the `support_requests` row with category `account` and the `profiles.deletion_requested_at` flag; deletion is manual and outside the app |
| Clean probe data | Verification runs use dedicated probe bookings; the live project was restored to its baseline (3 bookings, 2 transactions) after the `v1.0.0` pass |

### 15.13 Troubleshooting

| Symptom | Likely cause and fix |
|---|---|
| App shows the configuration error screen | `config/dev.json` missing or keys empty; run with `--dart-define-from-file=config/dev.json` |
| Confirmation or recovery email does not arrive | Free built-in mailer only reaches project team addresses (max 2/hour); configure custom SMTP or Send Email hook, and check spam; use the 60-second resend after waiting |
| Confirmation link opens the app but sign-in does not complete | `smartkabari://auth-callback` not added to Redirect URLs in the dashboard, or the link was opened on a different phone from the one that requested it; add the redirect and open the link on the same device with the app installed |
| Recovery link lands on Login / wrong screen | Ensure the installed build includes `RecoveryAwarePkceStorage` (`v1.1.0` or later); open the link on the same phone; the link must be the most recent one sent |
| Login says "Too many attempts…" | Supabase auth rate limit reached; wait a minute and retry |
| Collector stays on Pending after approval | The profile Realtime publication may not be applied (re-run `0012`), or the collector is signed into a different account; pull to refresh, tap Refresh status, or relaunch; verify `account_status = 'active'` |
| Open Jobs list errors or is always empty | Apply migrations through `0013` (including `0011` fix); confirm the collector is active, the booking is `requested` with no collector, in the same city and not the collector's own booking |
| Admin review entry does not appear | The account is not in `admin_users`; insert the row in SQL and restart the app; check `is_admin()` returns true |
| Notification list does not update live | `notifications` must be in the `supabase_realtime` publication (`0013`); pull to refresh as fallback |
| Release build fails on Windows with Kotlin incremental cache errors | Resolved in `c03431e` by disabling Kotlin incremental caches; if it recurs, run `flutter clean` and rebuild |
| Release build is debug-signed | `android/key.properties` is absent or `storeFile` path wrong; copy the example and check the keystore path relative to `android/` |
| Deep link does not return to the app | Check the manifest intent filter (`scheme smartkabari`, `host auth-callback`) and that only one app claims it; reinstall the current build |
| Supabase project paused (Free plan) | Restore it from the dashboard before a demo; data is retained |

---

## 16. Limitations and Future Work

The report states limitations plainly so that what is delivered can be judged separately from what was deferred.

### 16.1 Current Limitations

| Area | Limitation | Consequence |
|---|---|---|
| Push notifications | No FCM/APNs integration. Notifications are in-app only and appear when the user opens the app or when the feed is streamed | Users are not alerted while the app is closed; Profile alert switches store preferences only and the UI says so |
| Email delivery on Free plan | Built-in mailer reaches only team addresses and locks link-only templates; dashboard redirect/SMTP steps are not code | Outside users cannot complete verification/recovery until an operator completes those dashboard steps |
| Admin support tooling | Admin RPCs for listing and updating support tickets exist, but no admin screen ships | Operators handle tickets through the API/SQL; end users can still submit and track them in-app |
| Device verification of `v1.1.0` and `v1.2.0` | New screens (Welcome, Walkthrough, Verify email, Forgot/Reset password, Activity, Saved addresses, Support, Help, Legal, Admin review), profile/collector additions and the Kraft Ledger 2.0 redesign (logo palette and widgets, area picker, expanded catalogue, profile pictures, launcher icon and splash) have widget tests and static review but no on-device pass yet | Real-device layout, keyboard, deep-link exchange, TalkBack, picker usability and avatar upload are unconfirmed until §12.11 is executed |
| Live database vs repository | Migrations `0014`–`0016` and the expanded 78-material seed were applied to the live project by the operator on 23 December 2026 (operator-reported; audit output not archived), but the scripted live suites (RPC smoke, end-to-end matrix, admin probes) still date from the `v1.1.0` schema | The expanded schema has not been re-exercised by the scripted live suites and the 10-check audit result is not stored in the repository; the avatar, catalogue and area paths rest on the automated suite, static review and the operator run |
| Offline writes | No offline queue; reads stay visible and show a banner, but writes fail with a retryable message | Users must retry a request/confirm/cancel after connectivity returns; intentional for cash transactions |
| Automated on-device E2E | Live verification scripts are not stored in the repository, and there are no golden/integration tests | Reproducing live verification requires operator credentials and manual script setup |
| Localisation | English only; no Urdu or RTL | Reduced accessibility for Urdu-first users |
| Media and evidence | One optional profile picture is supported; there are no weigh proof photos, no ratings and no phone-number OTP | Trust beyond the profile picture relies on the recorded weights, the customer confirmation step and support follow-up |
| Payment | Cash only; no digital payment gateway | Consistent with the product scope, but no in-app payment trail beyond the recorded `CASH` transaction |
| Accounts | Account deletion is a reviewed request workflow, not self-service erasure, and there is no self-reactivation after suspension | Operator involvement is required for deletion and for suspended accounts |
| Shared devices | On-device preferences (theme, alert switches, estimate draft) are not per-user and survive sign-out | A second user on the same device inherits local preferences and draft (server data is isolated per user) |
| Release signing key | Stored only in a git-ignored local keystore | If the keystore is lost, the app cannot be updated under the same signing identity |

### 16.2 Known Deviations from the Master Specification

| Area | Master specification | As built | Reason |
|---|---|---|---|
| Icons | `phosphor_flutter` icons | Material vector icons with matching semantic names and sizes | `phosphor_flutter` 2.1.0 no longer compiles on Flutter 3.50 (`IconData` is final); logged 2026-12-10 |
| Seed prices / materials | §6.12 list (different glass/hard-plastic prices and copper) | Part A Step 7 list: newspaper 3000, cardboard 2200, PET 6000, hard plastic 3500, aluminium 32000, iron/steel 9000, glass 200, e-waste 15000 paisa/kg | Part A owner checklist treated as authoritative for demo seed data; aluminium covers the metal role and e-waste replaces copper |
| Walkthrough copy | — | Customer slide titled "Book a two-hour window" | Copy is loose; the actual picker and server offer three **3-hour** windows (9–12, 12–3, 3–6). The UI copy should be corrected in a future copy pass |
| Alert preferences | Push alerts implied by labels | Switches persist locally only; helper text states push is not enabled | No push provider in scope; avoids promising notifications the app cannot deliver |
| Admin support tickets | Admin tooling anticipated | RPCs only, no UI | Phases 1–3 focused on the user-facing support and deletion flows; admin UI deferred |
| Estimate draft persistence | Part B guide said "do not persist estimate drafts" | Drafts persist locally (`sk.estimate.draft`) and are restored on launch | Phase 4 deliberately added persistence so work is not lost; remains device-local and estimate-only |
| Email confirmation | Early plan: confirmation off for demo (no SMTP) | Confirmation stays **on** on the live project; demo accounts are pre-confirmed; link-first flow with optional OTP flag | Correct, secure default once dashboard email was enabled; free-plan template constraints handled with link-first auth |
| Milestone tags | `v0.3.0-flow` and `v0.8.0-rc` planned | Only `v0.1.0-foundation`, `v1.0.0`, `v1.1.0`, `v1.2.0` exist | Bookkeeping simplification after PR integration; no scope was cut |
| Phase 5 optional extras | Weigh proof photos, ratings, phone-number OTP, push, Urdu/RTL were optional | Deferred | Kept the release focused and truthful; documented 2026-12-21 |
| `v1.1.0` and `v1.2.0` release passes | Device pass expected before release | Released after automated and build verification, plus live API suites for `v1.1.0` and operator-applied migrations and audit for `v1.2.0`; device pass still pending | No emulator/device was available on the build host that day; gap disclosed in README, release notes and §12.11 |
| Collector Profile ownership | Part B owned `profile/**`; Part C had a profile tab | Shared `ProfileScreen` with Part B base, Part C collector summary, lead-owned Phases 4–5 sections and the post-`v1.1.0` avatar/account-status redesign | One screen serves both roles; split documented in §13.3 and §13.7 |
| Seed catalogue size | Eight demo materials in five categories | 78 materials across 10 categories in `0015` and `seed.sql`, with the original eight prices unchanged | Operator-approved expansion for a fuller catalogue; applied to the live project on 23 December 2026 |
| Profile pictures | Out of scope at `v1.1.0` ("no avatars") | Optional profile picture in a private `avatars` bucket with signed URLs and RPC-only metadata | Added after `v1.1.0` as an explicitly requested feature; no other media uploads were added |
| Pickup areas | Fixed 10 Islamabad areas, 2–40 characters | 271 searchable areas in six groups plus typed "Other", 2–64 characters (`0016`) | Real Islamabad addresses rarely fit a 10-area list or 40 characters |
| Design system revision | Kraft Ledger palette (moss, ochre, kraft) | Kraft Ledger 2.0 anchored to the SmartKabari logo (forest, leaf, lime) with logo-derived icons and splash | Kept the Kraft Ledger identity while aligning colour and assets with the product logo, as approved |

### 16.3 Operator Follow-Ups

These items are configuration or verification, not missing code, and are listed so they are not forgotten:

1. **Supabase Dashboard → Authentication → URL Configuration:** set **Site URL** to a real URL (not `localhost:3000`) and add `smartkabari://auth-callback` to **Redirect URLs**.
2. **Email delivery:** configure custom SMTP or a Send Email hook so confirmation and recovery emails reach addresses outside the Supabase team.
3. **Optional code mode:** if desired, add `{{ .Token }}` to the confirmation and recovery templates and build with `AUTH_EMAIL_OTP=true`.
4. **Device pass:** install `SmartKabari-v1.2.0.apk` from the latest GitHub release on an Android device/emulator and execute the manual checklist in §12.11 (22 rows); capture screenshots for the new and redesigned screens and add them to `docs/screenshots/` and Appendix E.
5. **Support ticket handling:** until an admin support UI exists, train operators on the two admin support RPCs (or SQL) and the deletion-request review process.
6. **Back up the upload keystore** and its passwords outside the repository.
7. **Migrations `0014`–`0016` — done:** applied to the live Supabase project with the updated `supabase/seed.sql`, and the 10-check `supabase/tests/security_audit.sql` was run by the operator on 23 December 2026 (operator-reported; output not archived in the repository). Remaining: execute the device checklist in §12.11 on the `v1.2.0` APK and, if desired, re-run the scripted live API suites against the expanded schema.

### 16.4 Future Work

| Direction | Idea | Why it matters |
|---|---|---|
| Push notifications | Integrate FCM (and an Edge Function or trigger-backed sender) and make the alert switches control real subscriptions | Users learn about acceptance, weighing and confirmation without opening the app |
| Admin support console | Add a fifth tab or separate screen in the admin area using the existing `admin_list_support_requests` and `admin_update_support_request` RPCs | Removes SQL from routine support handling and makes the notification on resolve visible end to end |
| Code-mode auth by default | Once custom SMTP is configured, switch templates to include both link and code and enable `AUTH_EMAIL_OTP` by default | 6-digit codes are more robust for users whose mail app opens links in the wrong browser/device |
| On-device automation | Add `integration_test` flows against a staging Supabase project and golden tests for key screens in both themes | Closes the verification gap permanently |
| Urdu / RTL | Add localisation with `flutter_localizations`, Urdu strings and RTL layout review | Broadens accessibility in the target market |
| Operational tooling | A price-management screen or script, scheduled backups, monitoring of error rates | Makes the system maintainable beyond a course demo |
| Trust features | Weigh proof photos (Supabase Storage, extending the private-bucket pattern now used for profile pictures) and a two-way rating after completion | Stronger evidence for disputes; platform quality signal |
| Digital payment option | Optional wallet/bank transfer recorded alongside cash | Useful for customers without exact change, without changing the cash-first flow |
| Notification preferences per user | Store switches server-side and honour them in trigger functions | Makes preferences consistent across devices |
| Account lifecycle | Self-service reactivation request and an operator-side deletion execution procedure with audit | Completes the account lifecycle |
| Multi-city expansion | City selection and per-city areas, collector matching and price lists | The current schema already carries `city`; only Islamabad is configured |
| Scale and cost | Move heavy live verification into a scheduled staging job; review Supabase plan limits | Keeps the Free plan adequate for the demo while supporting growth |

---

## 17. Conclusion

SmartKabari set out to make informal scrap pickup in Islamabad transparent for both sides: published per-kilogram reference rates, real weights recorded at the doorstep, totals calculated by the server rather than by whichever party holds the phone, and a numbered cash receipt for the customer's records. The project delivered that loop as a native Android application built with Flutter, Riverpod, go_router and Supabase, and released it twice.

The core loop works end to end. A customer estimates value, books a pickup with a price snapshot, and watches the booking update live as an approved kabariwala accepts it. The collector sees only the area, date, slot and estimated value before accepting; after the one allowed atomic acceptance, the address and contact details appear, the trip starts, and real weights are entered for every material. The server computes the final total from the snapshot price, the customer confirms the cash payment, and a numbered receipt and a permanent earnings entry are written. Along the way the database enforces the rules that matter: RPC-only writes, row locks on every transition, exact item-set validation, no client-writable admin privilege, and RLS that keeps users inside their own data until a booking connects them.

The second release, `v1.1.0`, extends the loop without weakening those rules. It adds a server-guarded Admin Review console with an audit log, link-first email verification and password recovery that work with the Free-plan Supabase mailer, saved addresses, an in-app activity feed generated by database triggers, support requests and a reviewed account-deletion workflow, onboarding, theme and preference settings, offline awareness, and accessibility polish. Most of those additions are new tables served by the same `SECURITY DEFINER` RPC pattern and tested by the same suites. After `v1.1.0`, the Kraft Ledger 2.0 redesign on `main` restyled the app around the logo palette with logo-derived branding, refreshed shared widgets, 78 materials in 10 categories, a searchable 271-area picker and optional profile pictures stored in a private bucket; it adds migrations `0014`–`0016`, which are committed but still need operator application to the live project. Automated verification now stands at 332 passing tests across 43 files with a clean analyzer and formatter; the live evidence — a 9/9 security audit from before the tenth check was added, 31/31 RPC smoke checks, 51/51 end-to-end checks, a passed concurrency race and 32/32 admin authorisation probes — belongs to the `v1.1.0` state (migrations through `0013`, eight-material seed).

The project also shows where the limits are. Neither the `v1.1.0` APK nor the `v1.2.0` release has yet been walked through on a physical device, the scripted live API suites predate migrations `0014`–`0016` (which were applied on 23 December 2026), push notifications are not enabled, operators still handle support tickets and email settings outside the app, and Urdu/RTL support is future work. These are stated rather than hidden. For a course project, the important result is not only that the screens exist, but that the team can explain why every rupee is computed in one place, why two collectors cannot claim the same job, why a customer cannot read another customer's ledger, and which evidence proves each of those claims. The three-member split — one foundation and integration owner, one customer-journey owner, one collector-workspace owner — let the work proceed in parallel without merge conflicts while keeping the security and money rules under one hand.

---

## 18. References

1. Flutter documentation — https://docs.flutter.dev
2. Dart documentation — https://dart.dev/guides
3. Supabase Documentation — https://supabase.com/docs
4. Supabase Flutter client reference — https://supabase.com/docs/reference/dart/introduction
5. Supabase — Row Level Security — https://supabase.com/docs/guides/database/postgres/row-level-security
6. Supabase — Database Functions — https://supabase.com/docs/guides/database/functions
7. Supabase — Realtime Postgres Changes — https://supabase.com/docs/guides/realtime/postgres-changes
8. Supabase — Auth (PKCE flow, email templates, custom SMTP) — https://supabase.com/docs/guides/auth
9. PostgreSQL Documentation — Row Security Policies — https://www.postgresql.org/docs/current/ddl-rowsecurity.html
10. PostgreSQL Documentation — PL/pgSQL Trigger Functions — https://www.postgresql.org/docs/current/plpgsql-trigger.html
11. PostgreSQL Documentation — Transaction Isolation — https://www.postgresql.org/docs/current/transaction-iso.html
12. Riverpod documentation — https://riverpod.dev
13. `go_router` package — https://pub.dev/packages/go_router
14. `supabase_flutter` package — https://pub.dev/packages/supabase_flutter
15. `shared_preferences` package — https://pub.dev/packages/shared_preferences
16. `url_launcher` package — https://pub.dev/packages/url_launcher
17. `intl` package — https://pub.dev/packages/intl
18. `flutter_lints` package — https://pub.dev/packages/flutter_lints
19. Material Symbols & Icons — https://fonts.google.com/icons
20. Fraunces (Undercase Type / Google Fonts, SIL Open Font License) — https://fonts.google.com/specimen/Fraunces
21. Inter Tight (Rasmus Andersson / Google Fonts, SIL Open Font License) — https://fonts.google.com/specimen/Inter+Tight
22. IBM Plex Mono (IBM / Google Fonts, SIL Open Font License) — https://fonts.google.com/specimen/IBM+Plex+Mono
23. Android Developers — App Links and deep links — https://developer.android.com/training/app-links
24. Android Developers — Sign your app — https://developer.android.com/studio/publish/app-signing
25. GitHub Docs — Workflow syntax for GitHub Actions — https://docs.github.com/en/actions/writing-workflows/workflow-syntax-for-github-actions
26. SmartKabari repository — https://github.com/sajidullahkhan08/SmartKabari
27. SmartKabari `v1.1.0` release — https://github.com/sajidullahkhan08/SmartKabari/releases/tag/v1.1.0
28. Project internal documents: `docs/00_MASTER_SPEC.md`, `docs/01_PART_A_SAJIDULLAH.md`, `docs/02_PART_B_NOUMAN.md`, `docs/03_PART_C_HASNAIN.md`, `README.md`

---

## Appendix A - Route Reference

All routes are defined in `lib/core/router/routes.dart` and registered in `lib/core/router/app_router.dart`. There are **32 `GoRoute` patterns** (the last one debug-only). Access is decided by the pure `routeRedirect` gate in §6.6 and re-checked by the server where data is involved.

| # | Route pattern | Screen | Who can reach it | Notes |
|---|---|---|---|---|
| 1 | `/welcome` | Welcome | Signed-out visitor on first run; signed-in users are redirected home | Onboarding gate when `welcomeSeen` is false |
| 2 | `/walkthrough?role=customer\|collector` | Walkthrough | Signed-out visitor; first sign-in per role | Redirected away once seen for the signed-in role |
| 3 | `/login` | Login | Signed-out | Signed-in users redirected to `profile.homeRoute` |
| 4 | `/signup?role=…` | Create account | Signed-out | Role query prefills the selector |
| 5 | `/verify-email?email=…` | Verify email | Signed-out after sign-up or unverified login | Email passed as query parameter |
| 6 | `/forgot-password` | Forgot password | Signed-out | Signed-in users redirected home |
| 7 | `/reset-password` | Reset password | Only while a recovery session is active | All other paths redirect here during recovery |
| 8 | `/pending` | Pending approval | Profile with `account_status = pending` | Only route allowed for pending profiles |
| 9 | `/suspended` | Suspended | Profile with `account_status = suspended` | Shows `status_reason` |
| 10 | `/admin` | Admin review | Allowlisted admin only | Non-admins redirected to their home; server re-checks |
| 11 | `/activity` | Activity & notifications | Signed-in active users | Reached from bell and Profile; redirects signed-out to login |
| 12 | `/support` | Support | Signed-in active users | Support form, history, deletion request |
| 13 | `/help` | Help & FAQ | Public (signed out or in) | Customer or collector FAQ by role; signed-out shows customer set |
| 14 | `/privacy` | Privacy policy | Public (signed out or in) | `LegalScreen(kind: privacy)` |
| 15 | `/terms` | Terms of use | Public (signed out or in) | `LegalScreen(kind: terms)` |
| 16 | `/customer/addresses` | Saved addresses | Active customer | Customer prefix; collectors redirected to Jobs |
| 17 | `/customer/home` | Customer home | Active customer | Shell branch 0; customer post-login home |
| 18 | `/customer/catalog` | Catalogue | Active customer | Shell branch 1 |
| 19 | `/customer/pickups` | Pickups | Active customer | Shell branch 2 |
| 20 | `/customer/profile` | Profile (customer mode) | Active customer | Shell branch 3 |
| 21 | `/customer/catalog/:materialId` | Material detail | Active customer | Parameter: material UUID |
| 22 | `/customer/estimate` | Estimate | Active customer | Accepts `state.extra` `List<BookingItemInput>` from Receipt "Book again" |
| 23 | `/customer/request` | Request pickup | Active customer | Accepts `state.extra` `List<BookingItemInput>` from Estimate |
| 24 | `/customer/pickups/:bookingId` | Booking detail | Booking participant (customer or assigned collector); customer UI | Optional `?created=1` banner; RLS limits non-participants |
| 25 | `/customer/pickups/:bookingId/receipt` | Receipt | Booking participant; customer UI | Read-only transaction view |
| 26 | `/collector/jobs` | Jobs (open pickups) | Active collector | Shell branch 0; collector post-login home |
| 27 | `/collector/active` | Active jobs | Active collector | Shell branch 1 |
| 28 | `/collector/earnings` | Earnings | Active collector | Shell branch 2 |
| 29 | `/collector/profile` | Profile (collector mode) | Active collector | Shell branch 3; same `ProfileScreen` |
| 30 | `/collector/jobs/:bookingId` | Job detail | Active collector with an open job | Taken state when no longer open |
| 31 | `/collector/active/:bookingId` | Weigh pickup | Active collector assigned to the booking | Parameter: booking UUID |
| 32 | `/dev/gallery` | Dev gallery | Debug builds only (`kDebugMode`) | Not registered in release builds |

**Startup outside the router:** `StartupGate` is rendered by `lib/app.dart` while the initial auth/profile load has no value and no error; `ConfigurationErrorApp` is rendered by `lib/main.dart` when `Env.isConfigured` is false. Unknown paths are handled by `errorBuilder`, which shows "That page does not exist." with a non-retryable error state and a button back to Customer Home.

---

## Appendix B - RPC Reference

All functions live in schema `public`. Every client-callable RPC is `SECURITY DEFINER` with `set search_path = ''`, and no `anon` execute grant exists. Volatile business functions lock rows and validate state as described in Chapter 7. Signature notation lists parameters without their types for brevity; exact types are in the migration files.

### B.1 Client-callable functions

| Function | Caller | Returns | Purpose in one line |
|---|---|---|---|
| `is_admin()` | Any authenticated user | `boolean` | True when `auth.uid()` is in `admin_users` |
| `update_my_profile(p_full_name, p_phone, p_city, p_area)` | Any authenticated user | profile row / void | Validates and updates own name (2–80), Pakistani phone, city, and area (empty clears it, otherwise 2–64 characters after trimming); cannot change role/status |
| `create_booking(p_address_line, p_area, p_city, p_pickup_date, p_slot, p_notes, p_items)` | Active customer | `uuid` | Validates input (address 10–160, area 2–64 after trimming, date today..+14), snapshots current prices for 1–8 unique materials, inserts booking and items, computes estimated total |
| `cancel_booking(p_booking_id)` | Booking's customer | `void` | Cancels only in `requested` or `accepted`; sets `cancelled_at`; triggers notifications |
| `confirm_booking(p_booking_id)` | Booking's customer | `void` | Confirms `weighed` booking, sets `completed`, inserts the single cash transaction with receipt number |
| `list_open_jobs()` | Active collector | table | Open `requested` bookings in the collector's city, excluding own, without PII (no address, notes, customer id/name/phone) |
| `get_open_job(p_booking_id)` | Active collector | `jsonb` | Same reduced projection for one open job, or `null` if unavailable |
| `accept_booking(p_booking_id)` | Active collector | `void` | Atomic conditional update `requested → accepted`, sets `collector_id` and `accepted_at`; loser gets `BOOKING_ALREADY_TAKEN` |
| `start_booking(p_booking_id)` | Assigned collector | `void` | `accepted → in_progress`, sets `started_at` |
| `submit_weights(p_booking_id, p_items)` | Assigned collector | `integer` (final total paisa) | Validates exact item set and 0–500,000 g per item, calculates line totals from snapshot price, sets `weighed` |
| `save_saved_address(p_label, p_address_line, p_area, p_city, p_address_id)` | Customer | `uuid` | Creates or updates own saved address; validates lengths (label 1–40, address 10–160, area 2–64, city 2–40), unique label and max 10 |
| `set_my_avatar(p_path)` | Any authenticated user | `void` | Stores the caller's avatar object key after checking the path is non-empty, ≤ 200 characters, has no `..` segment and starts with `<uid>/` (`INVALID_PATH`); sets `avatar_updated_at` (migration `0014`) |
| `clear_my_avatar()` | Any authenticated user | `void` | Clears `avatar_path` and updates `avatar_updated_at` (migration `0014`) |
| `delete_saved_address(p_address_id)` | Customer | `void` | Deletes one owned saved address |
| `mark_notification_read(p_notification_id)` | Notification owner | `void` | Sets `read_at` on own notification |
| `mark_all_notifications_read()` | Any authenticated user | `void` | Sets `read_at` on all own unread notifications |
| `create_support_request(p_category, p_subject, p_message)` | Any authenticated user | `uuid` | Creates a ticket after validating category, lengths and the 10-open-request cap |
| `request_account_deletion(p_reason)` | Any authenticated user | `uuid` | Sets `deletion_requested_at`, creates an `account` support ticket and confirmation notification |
| `cancel_account_deletion()` | Any authenticated user | `void` | Clears `deletion_requested_at`; ticket history remains |
| `admin_list_collectors(p_status)` | Admin | table | Review queue with email and verification state; optional status filter |
| `admin_review_collector(p_collector_id, p_action, p_reason)` | Admin | `void` | Approve / reject / suspend / reactivate with row lock, transition checks, self-action block and one audit row |
| `admin_list_audit(p_limit)` | Admin | table | Recent audit entries joined to human-readable labels |
| `admin_list_support_requests(p_status)` | Admin | table | Support queue; no UI shipped yet |
| `admin_update_support_request(p_request_id, p_status, p_admin_note)` | Admin | `void` | Updates status (`open` / `in_review` / `resolved`) and note; notifies the owner only when status changes to `resolved` |

### B.2 Trigger and internal functions

| Function | Fired by | Purpose |
|---|---|---|
| `handle_new_user()` | `after insert` on `auth.users` | Creates the `profiles` row from sign-up metadata; validates name/phone; collectors forced to `pending` |
| `notify_booking_events()` | `after insert or update` on `bookings` | Writes customer/collector notifications for requested, accepted, started, weighed, completed and cancelled transitions, returning early when status is unchanged |
| `notify_account_status()` | `after update` on `profiles` | Writes collector notifications for approved, rejected, suspended and reactivated transitions, including the admin reason |

### B.3 Sequence-backed defaults

| Sequence | Used by | Format |
|---|---|---|
| `slip_no_seq` | `bookings.slip_no` default | `SK-YYMMDD-####` |
| `receipt_no_seq` | `transactions.receipt_no` default | `SKR-YYMMDD-####` |

Clients never generate or supply slip or receipt numbers.

---

## Appendix C - Test File Inventory

The suite contains **43 test files**: 10 under `test/core/`, 32 under `test/features/` across 15 feature folders and `test/brand_assets_test.dart` at the root, plus the shared fakes file. "Declared cases" counts `test(` / `testWidgets(` declarations statically; the runner reports **332 passing tests** because some declarations expand into multiple cases. Lines are approximate file lengths.

| # | Folder | File | Declared cases | Lines |
|---:|---|---|---:|---:|
| 1 | (root) | `brand_assets_test.dart` | 4 | 81 |
| 2 | core | `app_router_test.dart` | 11 | 337 |
| 3 | core | `area_picker_test.dart` | 4 | 216 |
| 4 | core | `areas_test.dart` | 10 | 96 |
| 5 | core | `error_mapper_test.dart` | 3 | 96 |
| 6 | core | `formatting_test.dart` | 9 | 109 |
| 7 | core | `recovery_pkce_storage_test.dart` | 3 | 61 |
| 8 | core | `routing_test.dart` | 17 | 386 |
| 9 | core | `theme_test.dart` | 5 | 97 |
| 10 | core | `validators_test.dart` | 8 | 78 |
| 11 | core | `widgets_semantics_test.dart` | 3 | 58 |
| 12 | addresses | `saved_addresses_test.dart` | 12 | 337 |
| 13 | admin | `admin_review_test.dart` | 4 | 227 |
| 14 | auth | `auth_controller_test.dart` | 12 | 231 |
| 15 | auth | `auth_error_mapper_test.dart` | 4 | 83 |
| 16 | auth | `auth_screens_test.dart` | 13 | 471 |
| 17 | auth | `login_error_feedback_test.dart` | 2 | 109 |
| 18 | auth | `session_isolation_test.dart` | 1 | 116 |
| 19 | booking | `booking_action_controller_test.dart` | 6 | 145 |
| 20 | booking | `booking_detail_screen_test.dart` | 11 | 324 |
| 21 | catalog | `catalog_controller_test.dart` | 3 | 78 |
| 22 | catalog | `catalog_screen_test.dart` | 7 | 312 |
| 23 | catalog | `category_meta_test.dart` | 5 | 114 |
| 24 | catalog | `material_detail_test.dart` | 9 | 295 |
| 25 | collector | `active_jobs_test.dart` | 7 | 194 |
| 26 | collector | `earnings_test.dart` | 10 | 325 |
| 27 | collector | `job_detail_controller_test.dart` | 2 | 85 |
| 28 | collector | `job_detail_test.dart` | 9 | 264 |
| 29 | collector | `jobs_screen_test.dart` | 9 | 338 |
| 30 | collector | `weigh_test.dart` | 15 | 508 |
| 31 | estimate | `estimate_screen_test.dart` | 4 | 188 |
| 32 | home | `home_screen_test.dart` | 6 | 202 |
| 33 | notifications | `activity_test.dart` | 12 | 364 |
| 34 | onboarding | `onboarding_test.dart` | 9 | 258 |
| 35 | pickups | `pickups_screen_test.dart` | 11 | 438 |
| 36 | pickups | `receipt_screen_test.dart` | 9 | 313 |
| 37 | profile | `avatar_test.dart` | 10 | 310 |
| 38 | profile | `profile_screen_test.dart` | 10 | 493 |
| 39 | request | `request_form_controller_test.dart` | 3 | 132 |
| 40 | request | `request_screen_test.dart` | 5 | 267 |
| 41 | settings | `settings_test.dart` | 18 | 470 |
| 42 | support | `help_legal_test.dart` | 4 | 113 |
| 43 | support | `support_test.dart` | 11 | 373 |
| — | fakes | `test/fakes/fake_repositories.dart` (not a test file) | — | 638 |
| — | fakes | `test/fakes/fake_repositories.dart` (not a test file) | — | 638 |

**Result on the current repository (`main`):** `flutter test --reporter expanded` exits 0 with `+332: All tests passed!`. Static analysis `flutter analyze` reports no issues, and `dart format --output=none --set-exit-if-changed lib test` exits clean. At the `v1.1.0` tag the suite was 36 files / 288 tests.

---

## Appendix D - Decision Log Summary

The decision log is maintained in `docs/00_MASTER_SPEC.md` §13.4. This summary keeps every entry in date order, trimmed to decision and reason.

| Date | Decision | Reason |
|---|---|---|
| 2026-12-05 | New Flutter/Supabase repository; earlier Kotlin project archived | Course stack change; avoided Firebase/Gradle baggage |
| 2026-12-05 | Core loop only for v1 | A complete, honest loop beats many half-features |
| 2026-12-05 | Integer paisa and integer grams | Eliminates floating-point money errors and gives exact tests |
| 2026-12-05 | No admin role; operator uses SQL | Eliminates the privilege-escalation class of bugs |
| 2026-12-05 | Writes only through RPC; no table write grants | The server is the only source of truth |
| 2026-12-05 | No code generation (`freezed` / `riverpod_gen`) | Three parallel contributors would fight over generated files |
| 2026-12-05 | Kraft Ledger design system | Distinctive, feasible in Flutter, fits the product |
| 2026-12-05 | Email confirmation off for the demo | No SMTP on the free tier at the time; documented trade-off (later reversed) |
| 2026-12-05 | Riverpod without codegen + `go_router` | Testable, explicit, low merge surface |
| 2026-12-10 | Material icons replace `phosphor_flutter` 2.1.0 | The pinned Phosphor version no longer compiles on Flutter 3.50 (`IconData` is final) |
| 2026-12-10 | Seed follows Part A Step 7 prices and e-waste | Part A owner checklist is authoritative over master §6.12 for demo data |
| 2026-12-10 | Live project keeps email confirmation **on** | Dashboard access unavailable at first; demo users pre-confirmed and the app shows the confirmation message |
| 2026-12-21 | Phase 0: `admin_users` allowlist plus hidden in-app Kabariwala review console with audit log; `profiles` has no admin role | Improves approval UX without creating a client-writable privilege-escalation path; RPC-only writes, reasons, row locks and audit rows preserve server authority |
| 2026-12-21 | Keep email confirmation on; add in-app 6-digit OTP verification, `smartkabari://auth-callback` deep-link fallback, password reset and pending-screen auto-detect | Removes reliance on the broken `localhost:3000` redirect and gives clear verified/check-inbox UX; profile Realtime detects approval without manual refresh |
| 2026-12-21 | Phases 1–3: migration `0013_platform_enablers.sql` adds saved addresses, in-app notification feed with DB triggers and Realtime, support requests and account-deletion workflow, with owner-only RLS and RPC-only writes | Adds the next most valuable flows while keeping the security model unchanged: new tables are SELECT-only for authenticated clients, every write is a `SECURITY DEFINER` RPC with fixed `search_path`, notifications are generated by triggers so clients cannot forge them |
| 2026-12-21 | Phase 4: onboarding (welcome and role walkthroughs), local settings (theme and alert preferences), activity centre, offline banner/reconnect bus, saved-address reuse, receipt copy/share, collector sort and NEW badge, earnings summaries, profile links/stats, and accessibility polish (step semantics, live regions, retry only when retryable, 200% text-scale tests) | Makes the app feel complete without changing server authority; device-local settings avoid new backend scope and the accessibility pass fixed real issues found by tests |
| 2026-12-21 | Phase 5: defer optional extras — weigh proof photos, ratings, phone-number OTP; no push notifications and no Urdu/RTL in v1.1 | Keeps the release focused and truthful: in-app notifications and local alert switches ship now, while features needing paid storage/providers or extra review wait |
| 2026-12-21 | Phase 6: release `v1.1.0+2` after passing tests, clean analyze, live audit 9/9, RPC smoke 31/31, E2E 51/51, race test pass and build; Supabase Dashboard email-template/redirect steps remain an operator follow-up | Documents verified evidence and separates what was proven (live API/DB and widget tests) from what still needs an Android device (new-screen screenshots, TalkBack, 200% device pass) |
| 2026-12-21 | Free-plan auth: make the app link-first (confirmation and recovery links opened on the same phone via `smartkabari://auth-callback`); move 6-digit code fields behind `--dart-define=AUTH_EMAIL_OTP=true`; add `RecoveryAwarePkceStorage` so cold-start recovery links open `/reset-password` | Free projects created on/after 2026-06-03 using the built-in mailer cannot edit auth email templates (locked to link-only defaults) and the built-in mailer only reaches team addresses (max 2/hour). Link-first matches what Supabase actually sends; custom SMTP or a Send Email hook unlocks `{{ .Token }}` templates and real delivery, at which point the flag re-enables code entry |
| 2026-12-21 | Production prep: branded adaptive and legacy launcher icons (Kraft Ledger moss/paper "SK" slip); optional release signing via git-ignored `android/key.properties` (falls back to debug signing); README/spec free-plan notes | A release APK should not ship with the default Flutter icon or rely on an unconfigured signing step; keeping secrets out of Git preserves the repository's security contract |
| 2026-12-23 | Keep the Kraft Ledger identity and adopt Kraft Ledger 2.0 anchored to the SmartKabari logo (forest/leaf/lime palette, refreshed shared widgets, logo emblem on Welcome, logo-derived adaptive/legacy launcher icons and Android 12+ splash, generated by `tools/generate_brand_assets.py`); commit the report and redesign plan before implementing | Keeps the established paper-ledger identity while aligning colour and assets with the product logo; a checked-in generator keeps every density reproducible |
| 2026-12-23 | Profile pictures: private `avatars` bucket (2 MB, jpeg/png/webp), owner-folder Storage RLS, `set_my_avatar`/`clear_my_avatar` RPCs, one-hour signed URLs with initials fallback; client uploads then rolls back the object if the RPC fails | The profile row stores only an object key; Storage RLS and the RPC prefix check prevent pointing at another user's object while keeping metadata writes RPC-only |
| 2026-12-23 | Expand the catalogue to 78 materials across 10 categories (five new: textile, rubber, battery, organic, construction) with operator-reviewed seed prices; `0015` and the seed never rewrite an existing price | A fuller rate list makes the product useful beyond a demo; append-only pricing preserves the snapshot model and lets operators change rates safely |
| 2026-12-23 | Replace the 10-area dropdown and 40-character area limit with a searchable 271-area picker in six groups plus typed "Other", 2–64 characters, in UI validators, `0016` and three recreated RPCs | Islamabad addresses rarely fit a 10-area list or 40 characters; the database stores the chosen text with the same length rule everywhere |
| 2026-12-23 | Home quick actions become six equal tiles in a 2×3 grid (Book a pickup, Rates, Pickups, Saved addresses, Activity, Support) | Gives Activity and Saved addresses equal prominence and keeps the primary action first; matches the redesign plan §4.9 |
| 2026-12-23 | The redesign and its migrations (`0014`–`0016`) and expanded seed are committed to `main` before live application; the existing `v1.1.0` release and its live evidence stay labelled as such | Keeps the report truthful about what the live project and published APK actually contain while the operator applies the new migrations |
| 2026-12-23 | Operator applied migrations `0014`–`0016`, the expanded 78-material seed and the 10-check audit to the live project (operator-reported); release `v1.2.0+3` built from `main` (332 tests, clean analyze, signed release APK `SmartKabari-v1.2.0.apk`) and published on GitHub Releases | Publishes the Kraft Ledger 2.0 redesign; the device pass (§12.11) and a live re-run of the API suites against the expanded schema remain follow-ups |

---

## Appendix E - Screenshot Index

All 58 PNG files live in `docs/screenshots/` and were captured from the installed **`v1.0.0`** release APK on an Android API 34 emulator against the live Supabase project. They predate the Phase 0–6 screens and additions and the Kraft Ledger 2.0 redesign; those screens are covered by widget tests and the manual checklist in §12.11, and no redesigned screenshots have been captured yet.

| # | File | Screen / state | Theme |
|---:|---|---|---|
| 1 | `01-login.png` | Login | Light |
| 2 | `01-login-dark.png` | Login | Dark |
| 3 | `02-home-light.png` | Customer home | Light |
| 4 | `03-home-dark.png` | Customer home | Dark |
| 5 | `04-catalog-light.png` | Catalogue | Light |
| 6 | `04-catalog-dark.png` | Catalogue | Dark |
| 7 | `05-material-detail-light.png` | Material detail | Light |
| 8 | `05-material-detail-dark.png` | Material detail | Dark |
| 9 | `06-estimate-light.png` | Estimate | Light |
| 10 | `06-estimate-dark.png` | Estimate | Dark |
| 11 | `08-request-light.png` | Request pickup | Light |
| 12 | `08-request-dark.png` | Request pickup | Dark |
| 13 | `08-request-200-light.png` | Request pickup at 200% text scale — top | Light |
| 14 | `08-request-200-bottom-light.png` | Request pickup at 200% text scale — CTA | Light |
| 15 | `10-pickups-light.png` | Pickups | Light |
| 16 | `10-pickups-dark.png` | Pickups | Dark |
| 17 | `11-booking-detail-light.png` | Booking detail — requested / assigned | Light |
| 18 | `11-booking-detail-dark.png` | Booking detail — requested / assigned | Dark |
| 19 | `11-booking-detail-weighed-light.png` | Booking detail — weighed (final total) | Light |
| 20 | `11-booking-detail-weighed-bottom-light.png` | Booking detail — weighed, confirm card | Light |
| 21 | `23-booking-detail-completed-light.png` | Booking detail — completed with receipt action | Light |
| 22 | `12-profile-light.png` | Customer profile | Light |
| 23 | `12-profile-dark.png` | Customer profile | Dark |
| 24 | `13-collector-jobs-light.png` | Collector open jobs | Light |
| 25 | `13-collector-jobs-dark.png` | Collector open jobs | Dark |
| 26 | `14-job-detail-light.png` | Collector job detail | Light |
| 27 | `14-job-detail-dark.png` | Collector job detail | Dark |
| 28 | `18-active-jobs-light.png` | Collector active jobs | Light |
| 29 | `18-active-jobs-dark.png` | Collector active jobs | Dark |
| 30 | `15-weigh-accepted-light.png` | Weigh pickup — accepted, Start trip | Light |
| 31 | `15-weigh-accepted-dark.png` | Weigh pickup — accepted, Start trip | Dark |
| 32 | `16-weigh-input-light.png` | Weigh pickup — weight input | Light |
| 33 | `16-weigh-input-dark.png` | Weigh pickup — weight input | Dark |
| 34 | `19-weighed-light.png` | Weigh pickup — weights recorded, waiting | Light |
| 35 | `19-weighed-dark.png` | Weigh pickup — weights recorded, waiting | Dark |
| 36 | `17-weigh-200-light.png` | Weigh pickup at 200% text scale — top | Light |
| 37 | `17-weigh-200-dark.png` | Weigh pickup at 200% text scale — dark | Dark |
| 38 | `17-weigh-200-cta-light.png` | Weigh pickup at 200% text scale — CTA | Light |
| 39 | `17-weigh-200-bottom-light.png` | Weigh pickup at 200% text scale — bottom | Light |
| 40 | `20-earnings-light.png` | Earnings | Light |
| 41 | `20-earnings-dark.png` | Earnings | Dark |
| 42 | `21-collector-profile-light.png` | Collector profile | Light |
| 43 | `21-collector-profile-dark.png` | Collector profile | Dark |
| 44 | `22-receipt-light.png` | Receipt | Light |
| 45 | `22-receipt-dark.png` | Receipt | Dark |
| 46 | `24-login-error-light.png` | Login — mapped `invalid_credentials` error | Light |
| 47 | `25-talkback-home.png` | TalkBack — Home, initial focus | Light |
| 48 | `25-talkback-home-focus1.png` | TalkBack — Home, focus step 1 | Light |
| 49 | `25-talkback-home-focus2.png` | TalkBack — Home, focus step 2 | Light |
| 50 | `25-talkback-detail-focus1.png` | TalkBack — Booking detail, focus step 1 | Light |
| 51 | `25-talkback-detail-focus2.png` | TalkBack — Booking detail, focus step 2 | Light |
| 52 | `25-talkback-detail-status.png` | TalkBack — Booking detail, status stamp focus | Light |
| 53 | `26-talkback-jobs.png` | TalkBack — Collector jobs, initial focus | Light |
| 54 | `26-talkback-jobs-card.png` | TalkBack — Collector jobs, card focus | Light |
| 55 | `26-talkback-jobs-focus.png` | TalkBack — Collector jobs, focus step | Light |
| 56 | `27-talkback-weigh.png` | TalkBack — Weigh pickup, initial focus | Light |
| 57 | `27-talkback-weigh-start.png` | TalkBack — Weigh pickup, Start trip focus | Light |
| 58 | `27-talkback-weigh-focus.png` | TalkBack — Weigh pickup, focus step | Light |

**Reading the filenames.** Numbers are capture groups, not sequential screen numbers: `01` login, `02/03` customer home light/dark, `04` catalogue, `05` material detail, `06` estimate, `08` request pickup, `10` pickups, `11` booking detail, `12` customer profile, `13`–`21` collector workspace, `22` receipt, `23` completed booking detail, `24` login error, `25`–`27` TalkBack passes. Gaps in numbering (for example no `07` or `09`) are simply groups that were not needed as separate files.

---

## Appendix F - Glossary

| Term | Meaning in SmartKabari |
|---|---|
| **Kabariwala** | The local scrap collector; appears in the UI and copy as the friendly equivalent of the collector role |
| **Customer** | A user who sells scrap and requests pickups (`role = customer`) |
| **Collector** | A user who collects scrap; must be approved by an admin and have `account_status = active` to work |
| **Admin** | An operator whose account is in the SQL-seeded `admin_users` allowlist; not a profile role |
| **Booking / Pickup** | One request for a collector to visit and buy scrap; stored in `bookings` and identified by a slip number |
| **Slip number** | Human-readable booking reference `SK-YYMMDD-####`, generated by `slip_no_seq` |
| **Receipt number** | Human-readable payment reference `SKR-YYMMDD-####`, generated by `receipt_no_seq` on the transaction |
| **Estimate** | A local, non-binding calculation of scrap value from entered weights and current reference prices; never stored on the server and never an offer |
| **Reference rate / price** | The current published price per kilogram for a material (`material_prices.price_per_kg_paisa`), shown as `Rs X/kg` |
| **Price snapshot** | The reference rate copied onto each `booking_items` row when the booking is created; later rate changes do not alter existing bookings |
| **Final total** | `bookings.final_total_paisa`, computed by `submit_weights` from actual weights and the snapshot price; the customer confirms cash against this amount |
| **Paisa** | One hundredth of a Pakistani rupee; all money is stored and computed as integer paisa |
| **Gram** | The unit of weight stored in the database; UI accepts kilograms or grams and converts to integer grams |
| **Weigh slip / Slip card** | The paper-slip styled card (`WeighSlipCard`) used for receipts and visual specimens in the Dev Gallery |
| **Weighing** | The collector action of recording `actual_grams` for every booked material on a pickup in `in_progress` status |
| **Status stamp / StampChip** | The rotated, mono-style status label component that pairs text, icon and colour for booking/account statuses |
| **Kraft Ledger** | The app's design system: kraft-paper neutrals, ink, moss/forest green primary, leaf and lime logo accents, ochre accent, rust error, teal weighed, Fraunces/Inter Tight/IBM Plex Mono type |
| **Kraft Ledger 2.0** | The post-`v1.1.0` revision of the design system anchored to the SmartKabari logo: forest `#0B4A26`, leaf `#128309`, lime `#78CA10`, refreshed shared widgets and logo-derived brand assets |
| **Profile picture / avatar** | An optional image stored in the private `avatars` bucket under `<uid>/`; `profiles.avatar_path` holds the object key and the UI shows it through a one-hour signed URL or falls back to initials |
| **Signed URL** | A short-lived Storage URL minted for an authenticated request (`createSignedUrl(path, 3600)`), used because the `avatars` bucket is private |
| **Area picker** | The searchable sheet (`showAreaPicker` / `AreaPickerSheet`) listing 271 Islamabad areas in six groups with a typed "Other" entry of 2–64 characters |
| **RLS (Row Level Security)** | PostgreSQL policies that restrict which rows a signed-in user can select; SmartKabari relies on RLS for all reads |
| **RPC** | Remote procedure call — here a PostgreSQL function in the `public` schema invoked through Supabase's PostgREST endpoint; the only write path for clients |
| **`SECURITY DEFINER`** | A function that runs with the privileges of its owner rather than the caller; all business RPCs use it with `set search_path = ''` to prevent search-path hijacking |
| **Grant (table privileges)** | Permissions for `anon` and `authenticated` roles; SmartKabari grants SELECT only, so direct INSERT/UPDATE/DELETE is denied |
| **Realtime** | Supabase feature that streams row changes over WebSocket for subscribed tables (`bookings`, `profiles`, `notifications`) respecting RLS |
| **Provider** | A Riverpod unit of state or dependency, such as a repository provider, async controller or stream provider |
| **Controller** | A Riverpod notifier (`AsyncNotifier`, `Notifier`) that holds feature state and calls repositories; UI watches state and invokes methods |
| **Fake** | An in-memory test implementation of a repository interface used in unit and widget tests; never shipped in the app |
| **`AppFailure`** | The single error type features see: `code`, calm `message`, and `isRetryable` |
| **PKCE** | Proof Key for Code Exchange — the OAuth flow used by Supabase Auth; `RecoveryAwarePkceStorage` inspects the stored verifier to detect password recovery |
| **Deep link / callback** | The custom scheme `smartkabari://auth-callback` that returns email confirmation and password-recovery links to the Android app |
| **OTP (one-time password / code)** | Optional 6-digit email code mode enabled by `AUTH_EMAIL_OTP=true` when templates include `{{ .Token }}`; the default flow is link-first |
| **Link-first auth** | The default flow where the user opens the emailed link on the same phone and the app exchanges the code for a session |
| **Allowlist** | The `admin_users` table of operator account ids; the only source of admin privilege |
| **Audit log** | The append-only `admin_audit_log` table recording every admin decision (actor, target, action, old/new status, reason, time) |
| **Deletion request** | A reviewed request stored as a support ticket and `profiles.deletion_requested_at`; it does not erase the account immediately and can be cancelled |
| **Device-local preference** | Theme, onboarding flags and alert switches stored in `SharedPreferences` on the phone, not on the server |
| **`state.extra`** | The `go_router` mechanism used to pass initial estimate/request items between screens without putting them in the URL |
| **Routing gate** | The pure `routeRedirect` function that decides where an authenticated/signed-out/pending/suspended/recovery user may go |
| **Connectivity bus** | The client service that flips to offline on network/timeout failures, drives the offline banner and publishes reconnect epochs |
| **Service-role key** | A Supabase secret key that bypasses RLS; it is never placed in the app, `config/dev.json` or the repository |
| **Defined Done (DoD)** | The checklist in §14.5 that a task must satisfy before a PR can be merged |

---


