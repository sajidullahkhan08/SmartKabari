# SmartKabari — UI Redesign & Feature Plan

**Status:** Proposal — planning only, no code changed yet
**Date:** 23 December 2026
**Baseline:** `v1.1.0+2` (`main` @ `07b7925`), 36 test files / 288 passing tests
**Inputs:** 17 screenshots in `UI Screenshots/`, `Logo - SmartKabari.png`, full code review of theme, shared widgets and all 30 screen files
**Related:** [PROJECT_REPORT.md](PROJECT_REPORT.md) (describes the current v1.1.0 UI; facts such as "8 materials" and "10 areas" will need updating after implementation)

---

## 0. What this plan covers

| # | Request | Plan section |
|---|---|---|
| 1 | Parallel buttons / banners / tiles must be equal size and consistently styled | §2, §3, §4 |
| 2 | Consistent positioning and alignment (stop "stacked left-to-right") | §2.5, §4 |
| 3 | Centre where centring is expected (e.g. the "SmartKabari" title on login) | §2.5, §4.1 |
| 4 | Exhaustive Islamabad areas list (sectors, societies, towns, rural) | §5 |
| 5 | Exhaustive recyclable materials list | §6 |
| 6 | Whole-UI redesign — sections feel packed and hard to tell apart | §2, §3, §4 |
| 7 | Profile picture upload | §7 |
| 8 | Use `Logo - SmartKabari.png` as app logo/icon | §8 |
| + | Copy bugs, accessibility, light/dark parity, test updates | §9, §10 |

**Design direction in one line:** keep the "Kraft Ledger" identity that is already distinctive (paper tones, ink text, serif headings, monospaced numerals, receipt/slip motif) and rebuild it into a disciplined design system re-anchored to the logo's forest/leaf greens, with one shared component library, hard alignment rules, and clear space between sections.

---

## 1. Analysis — what is actually wrong today

The critique in the brief is accurate, and the cause is structural rather than cosmetic: the theme defines **colours, text styles and spacing constants, but no component themes**, so every screen hand-styles its own buttons, chips, cards and dropdowns. `AppTheme._make` (`lib/core/theme/app_theme.dart`) sets `ColorScheme` and `TextTheme` only — no `elevatedButtonTheme`, `outlinedButtonTheme`, `textButtonTheme`, `chipTheme`, `segmentedButtonTheme`, `tabBarTheme`, `listTileTheme`, `cardTheme`, `inputDecorationTheme`, `switchTheme` or `dropdownMenuTheme`.

### 1.1 Evidence from the code

| Area | Finding | File / location | Consequence seen in screenshots |
|---|---|---|---|
| Button hierarchy | `PrimaryButton` is bordered **and** carries `AppTokens.hardShadow`; `SecondaryButton` is a flat outline; quick chips are raw `OutlinedButton.icon` with their own style. | `widgets.dart` (~L246–396), `app_tokens.dart:27–31`, `customer_home_screen.dart` `_QuickChip` (~L185) | Buttons in one section look like three different design languages and have different heights/padding. |
| Hard shadow bug | `hardShadow` uses `AppColors.ink` in **both** light and dark themes. | `app_tokens.dart:27–31` | Primary buttons have a black offset shadow in light mode and an invisible one in dark mode. |
| Selected state | Three different "selected" treatments: `CategoryChips` fills with moss; Material `ChoiceChip` fills with `colors.kraft`; `SegmentedControl` fills `paperRaised` + border. | `category_chips.dart`, `catalog_screen.dart`, `widgets.dart` `SegmentedControl` | Users cannot tell what "selected" means across screens. |
| Area filters | Collector jobs uses a horizontal `ChoiceChip` row seeded from `Areas.all`; request/saved addresses use `AreaDropdown`. | `collector_jobs_screen.dart:158`, `widgets.dart:1233–1265` | Two different pickers, one of which cannot scale to hundreds of areas. |
| Tabs vs segments | Pickups uses its own underline tab look; collector screens and profile use segmented controls for the same job. | `pickups_screen.dart`, `profile_screen.dart`, `widgets.dart` `LedgerTabBar` / `SegmentedControl` | Same navigation concept, three visual treatments. |
| Labels | Form labels are mono uppercase (`AppTypography.label`, e.g. "Full name"); read-only row labels such as "Account status" use sans body text. | `widgets.dart` `AppTextField`, `LedgerRow` | Inconsistent label voice. |
| Page structure | `PaperScaffold` gives a 16 px padding and grain painter only; there is no shared `PageHeader`, `AppCard`, `Section` or `ListRow` primitive. | `widgets.dart:53–94` | Every screen invents its own header, spacing and dividers, so sections pack together with nothing separating them. |
| Home | 2 `Expanded` buttons (`Estimate value` / `Book a pickup`) followed by a `Wrap` of three intrinsic-width `_QuickChip`s (Saved addresses, Pickups, Support); `_PriceStrip` cards fixed 148×96; `_TrustStrip` in a `Wrap`. | `customer_home_screen.dart` | Uneven widths and heights; one orphan tile ("Support"); ragged wrapped lines; hero title fights with "See all". |
| Earnings | Three full-width stacked summary cards, then a segmented control, then a hero `MoneyText` repeating the total, then search and cramped rows where the amount floats mid-row. | `collector_earnings_screen.dart` | Repetition and weak column alignment; the most important number is said twice. |
| Catalogue | Giant empty search field; horizontally clipped category chips (`Gla…`); plain `DropdownButton` labelled "Sort Listed order" beside "Price list refreshed 12 d ago"; tall cards repeating "updated X d ago". | `catalog_screen.dart`, `category_chips.dart` | Controls dominate the content; the 8-item list ends up looking sparse while filters feel heavy. |
| Profile | Avatar initials circle "SK", name, role chip, status row, three mono-labelled fields, Save button, dashed divider, Preferences/Appearance segmented control, alerts switches, link tiles. | `profile_screen.dart` | Everything is one flat stack; there is no card group or section rhythm. |
| Auth | "SmartKabari" heading is left-aligned at the top of a tall form. | `login_screen.dart`, `signup_screen.dart`, `auth_widgets.dart` | Reads like a document, not a welcome screen; the brand never gets a moment. |
| Onboarding copy | Still mentions a "two-hour window" while slots are three hours (9–12, 12–3, 3–6). | `walkthrough_screen.dart` (verify in implementation) | Factually wrong copy. |
| Areas | `Areas.all` is a 10-entry const list (G-11, G-10, G-9, F-10, F-11, H-13, I-8, I-10, E-11, D-12). | `lib/core/config/areas.dart` | Blank/profile area selection in screenshots; non-sector Islamabad is unselectable. |
| Materials | 8 seeded materials in 5 categories; the DB `category` check only allows `paper, plastic, metal, glass, e_waste`. | `supabase/seed.sql`, `0003_materials_and_prices.sql`, `0010_catalogue_alignment.sql` | The catalogue is a thin slice of what households and shops actually sell as scrap. |
| Avatars | No `avatar` column, bucket, storage policy or picker anywhere. | `profile.dart`, `profile_repository.dart`, `supabase_profile_repository.dart`, migrations | Feature does not exist yet. |

### 1.2 What the screenshots show (current app)

- **Light and dark modes both look coherent in palette but inconsistent in components.** Dark mode is the weaker mode: shadows vanish, the `kraft` chip fill is low-contrast, and borders that read as paper rules in light mode read as faint noise in dark.
- **Vertical rhythm is flat.** Headings, helper text, fields and cards are separated by similar gaps, so nothing groups. The Profile and Home screens are the clearest examples: five or six logically different blocks sit at roughly the same spacing.
- **Horizontal alignment drifts.** Field labels, values, chips and card content start at different insets; amounts in earnings rows do not share a right edge; quick actions find no common grid.
- **The brand is absent.** No logo inside the app; the launcher icon is the placeholder green square with the old foreground. The login screen has no visual anchor.

### 1.3 Constraints that shape the plan

1. **Existing DB contracts.** Areas are free text (2–40 chars) checked in `create_booking`, `update_my_profile` and `saved_addresses` (`0013_platform_enablers.sql:21,74`). Materials are keyed by slug and need a price row to appear (`material_current_prices` inner-joins prices). Writes go through RPCs; reads are RLS-protected.
2. **RPC-only write model.** New features (avatar) must follow the same pattern: storage upload from the client, plus RPCs for metadata and validation.
3. **Free-plan / minimal dependencies.** `image_picker` is the only new package proposed for the avatar feature; icon regeneration can be done with a local script (Python + Pillow) and checked-in PNGs, or `flutter_launcher_icons` as a dev dependency (decision in §8).
4. **Test suite is label-sensitive.** Many tests find widgets by exact text ("Estimate value", "Listed order", "CUSTOMER", "G-11", `AreaDropdown` semantics). Copy and structure changes will require coordinated test updates (§9).
5. **No device/emulator is available in this environment** for visual sign-off. Structural/widget tests and golden-style widget tests can run headlessly; final visual pass must be on a device or emulator.
6. **Report deliverables** (`docs/PROJECT_REPORT.md`, `docs/PROJECT_REPORT.docx`) describe v1.1.0 and should be refreshed after the redesign lands (counts of areas, materials, tests, new screenshots).

### 1.4 Goals and non-goals

**Goals**
- One theme-level component system so no screen hand-styles a standard control.
- Predictable alignment grid and spacing rhythm in every screen.
- Exhaustive, searchable Islamabad area picker; exhaustive, searchable, categorised materials catalogue.
- Profile picture upload/remove with safe storage rules.
- Logo used as launcher icon, splash and in-app brand mark.
- Light and dark themes at parity; accessibility labels preserved or improved.
- All existing flows and test coverage kept green after coordinated updates.

**Non-goals (this pass)**
- No navigation/route restructuring, no new business flows, no payment changes.
- No backend migration for areas (free text remains valid); only document/data additions.
- No multi-language/i18n framework, no tablet-specific layouts beyond responsive max-width.
- No custom font additions unless a weight is missing.

---

## 2. Design direction: "Kraft Ledger 2.0"

Keep what makes SmartKabari recognisable and fix the discipline:

- **Keep:** warm paper background, near-black ink text, serif headings (Fraunces), sans body (InterTight), mono tabular numerals (IBMPlexMono), receipt/slip metaphors (`WeighSlipCard`, `ReceiptCard`, `PerforatedDivider`, `StampChip`), the 4-px spacing scale.
- **Change:** anchor greens to the logo; introduce surface tiers so cards separate from the page; define component themes; define a strict grid and alignment rule set; define one selected-state rule; make dark mode a designed theme, not an inversion.

### 2.1 Palette — re-anchored to the logo

Logo samples (from `Logo - SmartKabari.png`, 1254×1254): deep forest `#033A1A`/`#002010`, brand greens `#058A3A`, `#20AA3B`, `#128309`, lime accent `#78CA10`, pale mint `#F0FCEC`.

Proposed light palette (names are illustrative; exact values tuned during implementation with contrast checks):

| Token | Light | Dark | Use |
|---|---|---|---|
| `paper` | `#F5F1E7` | `#0E130F` | Page background |
| `paperRaised` | `#FFFDF8` | `#161D18` | Cards, inputs, sheets |
| `ink` | `#14201A` | `#EDF2EC` | Primary text |
| `inkSoft` | `#44524A` | `#B8C4BA` | Secondary text |
| `inkMuted` | `#66736A` | `#8E9B91` | Captions, placeholders |
| `rule` | `#DAD0BD` | `#2A342D` | Hairlines, card borders |
| `ruleStrong` | `#B7AA92` | `#3B473F` | Input borders, focus rings base |
| `forest` (primary) | `#0B4A26` | `#2FBF63` | Primary buttons, selected fills, links |
| `forestDeep` | `#033A1A` | `#033A1A` | Headings, pressed states, dark surfaces |
| `leaf` (accent) | `#128309` | `#78CA10` | Positive numbers, success accents, highlight ticks |
| `leafSoft` | `#E3F2E4` | `#17301E` | Success banners, selected chip backgrounds |
| `lime` | `#78CA10` | `#9BEA2A` | Sparingly: progress, logo accents, badges |
| `ochre` / `ochreSoft` | keep | keep | In-progress / pending stamps, warnings |
| `rust` / `rustSoft` | keep | keep | Errors, destructive |
| `teal` / `tealSoft` | keep | keep | Informational |
| `kraft` | `#E9DCC3` | `#2A2F27` | Neutral chip fill, empty-state icon disc |
| `onForest` | `#FFFFFF` | `#06170D` | Text on primary fills |
| `hardShadow` | `forestDeep` @ 100% | `#000000` @ 55% (subtle) | Offset shadow only in light; dark uses a 1-px light border instead |

Rules:
- Every colour lives in `AppColors` and is exposed through `KraftColors` (light and dark extension). No raw hex outside `app_colors.dart`.
- Forest replaces `moss` as the interaction colour; the logo's greens are the brand. Ochre stays a supporting stamp colour, not a second primary.
- In dark mode, elevation is expressed by **surface tier + 1-px border** (`rule`), not by shadows. `hardShadow` is not used in dark.

### 2.2 Tokens (`app_tokens.dart`)

Add to the existing spacing scale (4/8/12/16/24/32/48):

| Token group | Values | Purpose |
|---|---|---|
| Page gutter | `gutter = 20` (was 16) | Left/right page padding; 16 on screens < 360 px wide |
| Content max width | `contentMax = 560` | Centred column on wide phones/tablets |
| Section gap | `sectionGap = 32` | Between logically different sections |
| Block gap | `blockGap = 16` | Between cards within a section |
| Card padding | `cardPad = 16` (compact 12) | Inside every `AppCard` |
| Control heights | `controlSm = 40`, `controlMd = 48`, `controlLg = 56` | Chips 40, buttons/inputs 48, primary CTA 56 |
| Icon sizes | `iconSm = 18`, `iconMd = 22`, `iconLg = 28` | Consistent icon sizing |
| Radii | `radiusXs 4`, `radiusSm 8`, `radiusMd 12`, `radiusLg 16`, `radiusPill 999` | Inputs/buttons 10–12, cards 16, chips pill, sheets top 20 |
| Motion | keep 120/180/240 ms | Unchanged |

### 2.3 Typography roles (`app_typography.dart`)

| Role | Font | Size / weight | Where |
|---|---|---|---|
| `display` | Fraunces | 34 / 600 | Auth brand title, hero |
| `h1` | Fraunces | 28 / 600 | Screen titles (page header) |
| `h2` | Fraunces | 22 / 600 | Section titles, big numbers |
| `title` | InterTight | 18 / 600 | Card titles |
| `body` | InterTight | 15 / 400 | Body |
| `bodyStrong` | InterTight | 15 / 600 | Emphasis |
| `caption` | InterTight | 13 / 400 | Helper text, metadata |
| `label` | IBMPlexMono | 11–12 / 500, uppercase, letter-spacing 0.8 | **All** field labels and kickers — including `LedgerRow` labels |
| `mono` | IBMPlexMono | 13 / 400, tabular | Numerals, prices, slip IDs |
| `money` | Fraunces (hero) / mono (rows) | — | Unchanged, but always right-aligned in rows |
| `button` | InterTight | 15 / 600 | All button labels |

Rule: captions/labels never mix mono and sans for the same role. Section kickers (mono, uppercase, forest) + serif section title is the standard section heading.

### 2.4 Component library

Refactor `widgets.dart` (split into `lib/core/widgets/` files by concern, exporting the same names via a barrel `widgets.dart` so imports don't change) and add the missing primitives:

**Theme-level defaults (`app_theme.dart`)**
- `elevatedButtonTheme`, `outlinedButtonTheme`, `textButtonTheme` — shared shape (radius 12), height, text style, padding. `PrimaryButton` and `SecondaryButton` become thin wrappers over these.
- `inputDecorationTheme` — filled `paperRaised`, 1-px `ruleStrong` border, 2-px `forest` focus border, radius 12, mono label above field, consistent 16 px content padding, error text style.
- `chipTheme` — pill chips, 40 px height, defined selected/unselected colours.
- `segmentedButtonTheme`, `tabBarTheme`, `cardTheme`, `dividerTheme`, `listTileTheme`, `switchTheme`, `snackBarTheme`, `dialogTheme`, `bottomSheetTheme`, `dropdownMenuTheme` / `menuTheme`.
- `iconTheme` — default 22, `inkSoft`.

**New / revised shared widgets**

| Widget | Purpose | Rules |
|---|---|---|
| `PageHeader` | Standard top of every screen: optional back button, mono kicker, serif title, optional subtitle, optional trailing action. | Title left-aligned by default; optional `center: true` for auth/onboarding/empty screens. No screen builds its own `Row` header. |
| `AppCard` | The one card container: `paperRaised`, 1-px `rule` border, radius 16, padding 16, optional tap ripple, optional `onTap` + chevron. | No ad-hoc `Container(decoration: BoxDecoration(...))` in feature screens. Elevation comes from border + surface tier. |
| `SectionHeader` (revised) | Mono kicker + serif title + optional text action; `trailing` removed in favour of `actionLabel`/`onAction`. | Action sits on the title baseline; never wraps beside a long title (title gets `Expanded`, action `Flexible` single line). |
| `ActionButton` (`PrimaryButton` / `SecondaryButton`) | `size` (sm/md/lg) and `fullWidth`; height fixed per size; same radius, same label style; primary filled `forest`, secondary `paperRaised` + `ruleStrong` border. | Buttons in the same row are always the same size and arranged in an `ActionGrid` / `Row` of equal `Expanded` cells. |
| `ActionTile` | Square-ish quick-action tile: icon disc + label + optional badge, equal height. | Used in 2- or 4-column grids (`ActionGrid`), replacing `_QuickChip` and `_QuickAction`. |
| `ActionGrid` | Lays out `ActionTile`s in equal-width columns with equal heights. | Default 2 columns; 3-column variant only if labels ≤ 12 chars. |
| `SegmentedTabs<T>` (replaces `SegmentedControl`, keeps `LedgerTabBar` as alias if needed) | One selected-control for all tab/filter switching. | Selected = `forest` fill with `onForest` text; unselected = transparent with `inkSoft` text. Same in light/dark. |
| `FilterChipRow` | Horizontally scrollable chips with fade edges and a selected state matching `SegmentedTabs`. | Never clipped mid-word without fade affordance; scrolls to keep selected visible. |
| `AppTextField` (revised) | Mono label above, helper/error below, consistent icon slot, optional prefix. | Label, hint, helper and error all share the same left inset. |
| `AppDropdownField<T>` | Themed dropdown with the same look as `AppTextField`; used for Area, Sort, etc. | Replaces raw `DropdownButton` / `DropdownButtonFormField` in feature code. |
| `AreaPicker` | Searchable bottom sheet picker for areas (see §5). | Trigger looks like `AppDropdownField`; opens sheet with search, groups, "Other" field. |
| `StatusBanner` (revised) | Same API, tokens file; includes icon disc and optional action. | Full width, radius 12, consistent vertical padding. |
| `EmptyState` / `ErrorState` (revised) | Centred column with icon disc, serif title, caption message, primary/secondary actions; optional compact variant for in-card use. | Centred by definition. Icon disc uses `leafSoft`/`kraft`. |
| `LedgerRow` / `ListRow` | Standard row: leading icon/slot, title, subtitle, trailing value/chevron. | Trailing value right-aligned, mono for numbers; row min height 52; dividers inset to text start. |
| `InfoNote` (keep) | Dashed-border note. | Unchanged visually except tokens. |
| `ProfileAvatar` | Circular avatar with image or initials fallback; sizes 32/48/72/96. | See §7. |
| `BrandMark` | In-app logo widget: full logo or emblem + wordmark, sizing, optional dark/light variant. | See §8. |
| `SkeletonBox` / `SkeletonCard` (keep) | Loading placeholders. | Unchanged API. |
| `PriceTag` / `MoneyText` / `StampChip` / `KgField` / `SlotPicker` / `WeighSlipCard` / `ReceiptCard` / `PerforatedDivider` / `BookingTimeline` | Keep, restyle with new tokens. | Slip/receipt motif preserved. |

### 2.5 Alignment and layout rules (binding for every screen)

1. **One page gutter.** Every screen uses `PaperScaffold` with gutter 20 and content max-width 560 centred. No screen adds its own horizontal padding that differs, except full-bleed horizontal scrollers whose first/last item aligns to the gutter.
2. **Left alignment by default; centred by design.** Left-align: headers, forms, lists, cards, detail pages. Centre: auth/onboarding brand blocks (`Login`, `SignUp`, `Verify email`, `Forgot/Reset password`, `Pending`, `Suspended`, the brand header of `Welcome`/`Walkthrough`), `EmptyState`, `ErrorState`, dialogs, and single-value hero stat cards. Rule of thumb: if the element is a **destination** (a message or a brand moment with no scannable list), centre it; if the user **scans or edits**, left-align.
3. **Equal siblings.** Any two or more controls that are siblings in one section and have the same role must share the same component, width and height: use `Row` + `Expanded` (gap 12) or `ActionGrid`. Never mix `Expanded` buttons with intrinsic-width chips in the same group. A grid is always filled — no orphan tile in a 2-column grid (use 3 columns for 3 tiles, or a full-width last row).
4. **Vertical rhythm.** Elements are spaced by role, not ad hoc: screen header → 24; section → 32; section header → 12; card → card 16; within a card 12; label → field 6; field → next field 16.
5. **One primary action per viewport.** A screen shows at most one filled primary button above the fold; secondary actions use the outlined style. Destructive actions use rust and are never filled primary.
6. **Right edge for numbers.** Prices, amounts and counts in rows are right-aligned (`MoneyText` + `Expanded` title), never floating mid-row.
7. **Sectioning is visible.** Each section is either an `AppCard` or is headed by `SectionHeader`. Never place two unrelated groups in one card; never stack two cards without `blockGap`.
8. **Touch targets.** Minimum 48×48 for anything tappable (chips may be 40 px visually but with 48-px hit area).
9. **Light and dark parity.** Every colour comes from `KraftColors`; no `Colors.black`/`Colors.white`/hard-coded greys in widgets. A widget test renders key widgets in both themes to catch missing tokens.
10. **Accessibility.** Keep semantic labels on `AreaDropdown` (use `Semantics` with the "Area" label so existing semantics tests still find it), keep testable text labels, maintain ≥ 4.5:1 contrast for body text and ≥ 3:1 for large text/controls in both themes.

---

## 3. Implementing the design system (file-level)

1. **`lib/core/theme/app_colors.dart`** — add the palette tokens from §2.1; keep existing field names where possible (`moss` maps to `forest`, `mossDeep` to `forestDeep`) so untouched call sites compile; add `onForest`, `leaf`, `leafSoft`, `lime`, `surfaceTier2`. Extend `KraftColors` (light/dark) with all of them.
2. **`lib/core/theme/app_tokens.dart`** — add layout/control/radius tokens (§2.2); fix `hardShadow` to come from `KraftColors.hardShadow` (no longer a static const using `AppColors.ink`).
3. **`lib/core/theme/app_typography.dart`** — add `bodyStrong`, `button`; keep existing getters.
4. **`lib/core/theme/app_theme.dart`** — populate all component themes listed in §2.4; wire `scaffoldBackgroundColor`, `appBarTheme` (transparent, no elevation, matching page), `dividerTheme`, `textSelectionTheme`, `splashFactory: InkSparkle`/`InkRipple` consistent. Add a `ThemeExtension`-based `hardShadow` lookup.
5. **`lib/core/widgets/`** — split `widgets.dart` into:
   - `scaffold.dart` (`PaperScaffold`, `PageHeader`)
   - `controls.dart` (`PrimaryButton`, `SecondaryButton`, `ActionTile`, `ActionGrid`, `SegmentedControl`, `FilterChipRow`)
   - `inputs.dart` (`AppTextField`, `AppDropdownField`, `AreaPicker`, `KgField`, `SlotPicker`)
   - `surfaces.dart` (`AppCard`, `SectionHeader`, `LedgerRow`, `ListRow`, `InfoNote`, `StatusBanner`, `PerforatedDivider`)
   - `feedback.dart` (`EmptyState`, `ErrorState`, `LoadingBlock`, `SkeletonBox`, `SkeletonCard`)
   - `data.dart` (`MoneyText`, `PriceTag`, `StampChip`, `WeighSlipCard`, `ReceiptCard`, `BookingTimeline`, `ProfileAvatar`, `BrandMark`)
   - keep `widgets.dart` as a barrel exporting all of the above (zero import churn in features).
6. **`lib/core/widgets/offline_banner.dart`** — restyle with the token set.
7. **`tools/` or `scripts/`** (or `docs/tools/`) — icon generation script (§8); keep out of `lib/`.

Order matters: theme first, then widgets, then screens. Each phase should leave `flutter analyze` and `flutter test` green.

---

## 4. Screen-by-screen redesign

Notation: **Now** = current state; **Change** = what the redesign does. Screens not explicitly called out inherit only the shared component/theme changes.

### 4.1 Auth & onboarding (centred brand moment)

Applies to: `login_screen.dart`, `signup_screen.dart`, `verify_email_screen.dart`, `forgot_password_screen.dart`, `reset_password_screen.dart`, `pending_approval_screen.dart`, `suspended_screen.dart`, `welcome_screen.dart`, `walkthrough_screen.dart`, `auth_widgets.dart`.

**Now:** left-aligned "SmartKabari" heading at the top of a tall form; no logo; role chooser in sign-up is two bespoke cards; each auth screen re-implements header layout.

**Change**
- Introduce an `AuthScaffold` (or `PaperScaffold(centerHeader: true)`) used by all auth screens:
  - Centred `BrandMark` emblem (96–112 px) at the top with the "SmartKabari" serif wordmark and the tagline in caption text, centred.
  - A centred serif screen title (e.g. "Welcome back", "Create your account") + centred one-line subtitle.
  - Then the form (left-aligned labels, full-width 48-px fields, 16-px gaps) inside a single `AppCard` or directly on paper with consistent gutter — pick one (card) so the form reads as a unit.
  - Primary button full width (56 px); text links centred below ("New here? Create an account", "Forgot password?").
- **Welcome:** centred logo lockup (use full `Logo - SmartKabari.png` with rounded corners or the emblem), serif tagline, two stacked full-width buttons (`Get started` primary, `I already have an account` secondary), centred legal caption.
- **Walkthrough:** centred illustration/icon per step, centred title + body, step dots (lime active / rule inactive), bottom row `Back` (text) / `Next` or `Continue` (primary) as equal-width buttons, `Skip` top-right. Role-aware copy kept; **fix "two-hour window" to match the actual 3-hour slots** (9 am–12 pm, 12–3 pm, 3–6 pm).
- **Sign-up role chooser:** replace bespoke `_RoleOption` cards with a 2-column `ActionGrid` or two equal `SelectableCard`s (same height, icon, title, one-line description, selected = forest border + leafSoft fill + check icon). Description text for Kabariwala admin-review stays, but as a single `InfoNote` below the grid rather than inside one card.
- **Verify email / Forgot / Reset / Pending / Suspended:** centred icon disc + serif title + caption + full-width primary and secondary buttons; Pending/Suspended keep status info in `AppCard`s with mono labels.
- Keep every test-visible string that tests rely on (e.g. "CUSTOMER", "KABARIWALA", button labels) unless listed in §9.

### 4.2 Customer Home (`customer_home_screen.dart`)

**Now:** hero title + "See all" link; a 2-button row; a `Wrap` of three different quick chips; fixed-size horizontal price cards; wrapped trust strip; recent activity list; sections pack into each other. In screenshots it reads as a long stack of unrelated widths.

**Change (top to bottom)**
1. **Header row:** left — mono kicker "ISLAMABAD · SCRAP LEDGER", serif greeting "Assalam-o-Alaikum, {firstName}" (or "Salam, {firstName}"); right — `ProfileAvatar` (48 px, tappable → Profile, shows uploaded picture or initials). This gives the home screen the avatar and removes the plain text-only top.
2. **Hero `AppCard` (estimate teaser):** serif title "What's your scrap worth?", caption "Rates updated {relative time}", full-width primary `Estimate value` button. "See all" becomes a `SectionHeader` action for the rates section, not a wrap-prone link beside the title.
3. **Quick actions section** — `SectionHeader("QUICK ACTIONS", "What do you need?")` then `ActionGrid` of 4 equal tiles in 2 columns (or 5 with a full-width last tile):
   - `Book a pickup` (primary-tinted tile, calendar icon)
   - `Rates` (catalogue)
   - `Saved addresses`
   - `Pickups` (with active-count badge if any)
   - `Support` (help icon) — if 5 tiles, `Support` spans full width as an outlined `ListRow`-style tile, or add a 6th tile `Activity` to complete 2×3. **Decision:** use 2×3 grid: Book a pickup, Rates, Pickups, Saved addresses, Activity, Support. All tiles identical size (equal `Expanded` in both axes), height computed for two-line labels, icon disc 40 px, selected/none states consistent.
4. **Rates strip:** `SectionHeader("TODAY'S RATES", "Live scrap rates", action: "See all")`; horizontal `SizedBox(height: ~124)` list of `AppCard` price tiles (fixed width 152, consistent internal padding, serif/mono price top, material name + category caption below). Keep horizontal scroll but align first card to the gutter and show a trailing fade/peek.
5. **Trust strip:** convert from `Wrap` to a single `AppCard` with three `ListRow`-style rows (icon + title + caption) or a 3-column equal grid with centred items. **Decision:** 3-column equal grid inside one card, centred icon/title/caption per cell, divider between columns. No ragged wrap.
6. **Active pickup banner (if any):** `StatusBanner`/`AppCard` with status stamp and `View pickup` action.
7. **Recent activity:** `SectionHeader("RECENT", "Latest pickups", action: "See all")`, up to 3 `AppCard` rows or a single card of `LedgerRow`s; `EmptyState(compact)` if none.
8. All section gaps 32, card gaps 16.

### 4.3 Catalogue (`catalog_screen.dart`, `category_chips.dart`, `material_row.dart`)

**Now:** oversized empty search field; clipped horizontal chips; native-looking sort dropdown; "Price list refreshed 12 d ago" beside the sort control; tall cards repeating update time; only 8 items / 6 category options.

**Change**
- **Sticky header block:** `PageHeader(kicker: "CATALOGUE", title: "Scrap rates", subtitle: "Islamabad · per kg")`. Below it a **compact search row**: `AppTextField` (48 px, search icon, hint "Search materials or categories", clear button) with a `Filter`/sort icon button beside it (48×48, opens a bottom sheet or menu with the four sort options as a radio list). Remove the always-visible `DropdownButton`.
- **Category chips:** `FilterChipRow` — horizontally scrolling chips with edge fade; add icons optional; selected = forest fill/onForest text; "All" first. With 10 categories the row scrolls fully; the selected chip is auto-scrolled into view. Remove clipped text (`Gla…`).
- **Refresh note:** move "Rates updated {relative}" into a caption row under the search (or inside the list header) as `caption` with a clock icon, not beside a dropdown.
- **Result summary row:** left "N materials" caption; right sort label as a small text button opening the sort sheet. This keeps sort discoverable without a heavy native dropdown.
- **List:** replace tall `MaterialRow` cards with compact `ListRow`-inside-`AppCard` rows grouped by category header (mono kicker + category name), or a single `AppCard` with `LedgerRow`s: left category icon disc (40 px), title (material name), subtitle (category + "updated {relative}"), right `PriceTag` (right-aligned, mono). Group headers only in "All" view. Long lists (60–90 items) become scannable; search filters across name + category + aliases.
- **Empty search result:** centred `EmptyState` ("No materials match", clear-search action).
- **Loading:** `SkeletonCard` list of 6 rows.
- Keep `CatalogSort` enum and its labels ("Listed order", "Name (A-Z)", "Price: high to low", "Recently updated") and the semantics of `MaterialRow` where tests rely on it — prefer evolving `MaterialRow` in place to the new row design rather than deleting the class name.
- **Material detail (`material_detail_screen.dart`):** `AppCard` header with icon disc, name, category chip, large serif price + "/kg"; `InfoNote` about final weighing; primary "Estimate value" and secondary "Request pickup" full-width buttons; "Rate history" section with `LedgerRow`s if available. Centred empty/error states.

### 4.4 Estimate (`estimate_screen.dart`)

- `PageHeader(kicker: "ESTIMATE", title: "What's it worth?")`.
- Materials grouped by category in a single `AppCard`: each row = icon disc, name + price/kg caption, `KgField` (compact, 48 px) right-aligned. Add-material affordance: a "Add material" outlined row/button opening a searchable bottom sheet (uses the expanded catalogue, §6) rather than a long dropdown.
- Sticky bottom summary `AppCard`: "Estimated total" label + hero `MoneyText`, caption "Final amount is set after weighing", full-width primary "Request pickup" (disabled until at least one weight > 0), secondary "Clear".
- Empty state: centred `EmptyState` with "Browse rates" action.

### 4.5 Request pickup (`request_screen.dart`)

- `PageHeader(kicker: "NEW PICKUP", title: "Request a pickup")`.
- Group fields into `AppCard` sections with `SectionHeader`-style mini headings: **Pickup address** (Saved addresses quick-pick chips if any, address line, `AreaPicker`, city), **When** (`SlotPicker` with the three slots as equal-width selectable cells, date picker row), **Materials** (summary of items + "Edit" link back to estimate), **Notes** (optional multiline).
- `SlotPicker`: three equal-width `SelectableCard`s in one row (equal height, centred day/time, selected = forest border + leafSoft fill) instead of unequal chips.
- `AreaPicker` replaces `AreaDropdown` trigger (see §5.3); validation, focus and scroll-to-error behaviour kept (`_areaKey`, `_areaFocus`).
- Sticky bottom bar (above safe area): estimated total (mono) left, primary "Confirm request" right; on narrow screens a full-width button above the total line.
- Error/validation banners: `StatusBanner(tone: error)` at the top of the relevant card, same for all fields.

### 4.6 Pickups, Booking detail, Receipt (`pickups_screen.dart`, `booking_detail_screen.dart`, `receipt_screen.dart`)

- **Pickups:** `PageHeader(kicker: "PICKUPS", title: "Your pickups")`. Replace the custom underline tab look with `SegmentedTabs` (Active / Completed, or the existing two tabs) inside a full-width `paperRaised` pill container. Each pickup is an `AppCard` `LedgerRow`: slip number (mono) + date, status `StampChip` right, area/slot caption, item count. `EmptyState` (centred) with "Request a pickup" action. Loading skeletons.
- **Booking detail:** top `AppCard` with slip no + status stamp + `BookingTimeline`; separate `AppCard`s for Address, Schedule, Items (rows with right-aligned kg and amount), Total (mono, right-aligned). Action bar at bottom: one primary action depending on state, secondary (cancel / contact) beside it as equal-width buttons. `StatusBanner` for explanations.
- **Receipt:** keep slip/receipt metaphor; centre the receipt card content (slip ID, date, items table with left names / right mono amounts, dashed `PerforatedDivider`, total), centre the "Share / Done" action pair as equal buttons. This is a "destination" screen, so a centred column is appropriate.

### 4.7 Saved addresses (`saved_addresses_screen.dart`), Activity (`activity_screen.dart`), Support/Help/Legal

- **Saved addresses:** `PageHeader` + list of `AppCard` address tiles (`label` as title, address lines as caption, right chevron; edit/delete in an overflow menu or swipe). Tap-to-select mode keeps check indicator. Add-address form opened as bottom sheet with `AppTextField`s, `AreaPicker`, city; actions `Cancel` (text) and `Save` (primary) equal width. The area list comes from the new grouped dataset (§5) rather than `savedAddressAreas = Areas.all`.
- **Activity:** `PageHeader`; grouped by day ("Today", "Yesterday", date) with mono day headers; each notification a `ListRow` in `AppCard`s with unread dot, title, caption, relative time right. Centred `EmptyState`.
- **Support / Help / Legal:** `PageHeader`; help sections as `AppCard`s with `LedgerRow`s; legal pages readable typography (max width 560, body 15/1.5, h2 sections). Support form uses themed inputs and full-width primary button.

### 4.8 Collector workspace (`collector_jobs_screen.dart`, `collector_job_detail_screen.dart`, `collector_active_jobs_screen.dart`, `collector_weigh_screen.dart`)

- **Jobs (open jobs):**
  - `PageHeader(kicker: "OPEN PICKUPS", title: "Jobs near you")`.
  - **Area filter redesign:** replace the `ChoiceChip` row of `[null, ...Areas.all]` with a single `filter` button/chip that shows the active area or "All areas" and opens the `AreaPicker` sheet (§5.3). Beside it a `FilterChipRow` is not needed; instead show a clearable active-filter chip under the header when set. This scales to hundreds of areas.
  - Job cards: `AppCard` with top row (area + slot as mono/caption, estimate `PriceTag` right-aligned), middle row (kg, item count), bottom full-width primary "View / Accept" (or the whole card taps through). Equal heights by fixed structure; amount always right-aligned.
  - Refresh indicator, centred `EmptyState` ("No open jobs right now", with retry), `ErrorState`.
- **Job detail:** `AppCard`s for Summary, Area & schedule, Items (reduced projection — no customer PII), then sticky primary "Accept pickup" (disabled while pending) + secondary "Back". Acceptance errors as `StatusBanner(error)`.
- **Active jobs:** `SegmentedTabs` or sectioned list (Accepted / On the way / Weighing) using `SegmentedTabs`; cards like jobs with primary CTA "Start trip" or "Weigh pickup".
- **Weigh pickup:** `PageHeader`; each material row = name + price caption left, `KgField` right (right-aligned digits), computed amount right under it; bottom summary `AppCard` with total in hero `MoneyText`, `InfoNote` "Customer confirms before cash is recorded", primary "Submit weights" full width. Keyboard-safe scrolling.

### 4.9 Collector earnings (`collector_earnings_screen.dart`)

**Now:** three full-width stacked cards (Today / This week / This month) → segmented control → hero total repeating the figure → search → cramped rows with mid-row amounts.

**Change**
- `PageHeader(kicker: "EARNINGS", title: "Your earnings")`.
- **One hero `AppCard`:** mono kicker "TOTAL EARNED" + serif total `MoneyText` (large) + caption "From N completed pickups". Remove the duplicated hero figure.
- **Period selector:** `SegmentedTabs(periods)` (Today / This week / This month) directly under the hero, full width. Period figures move into a **3-column equal stat row inside the hero card** or into the selected segment's caption — do not repeat three stacked cards. Chosen: 3-column stat strip under the hero within the same card (each column centred: caption label + mono value), selected period highlighted by the segmented control.
- **Search + list section:** `SectionHeader("PAYOUTS", "Completed pickups", trailing count optional)`; compact search field (48 px). Each payout row = `ListRow` inside `AppCard` or grouped card: left slip + date (mono title + caption), right amount mono bold + status caption, right-aligned in a fixed-width trailing column; chevron if tappable. Dividers inset to text start.
- Centred `EmptyState` ("No payouts yet", with "Find jobs" action for collector); `ErrorState`; skeletons for loading.

### 4.10 Profile (`profile_screen.dart`) — also the avatar host (§7)

**Now:** flat stack of avatar initials + name + role chip + status row + mono fields + save + dashed divider + preferences + appearance segments + alert switches + links, all at similar spacing.

**Change (grouped cards, 32-px between groups)**
1. **Identity header (centred):** `ProfileAvatar` 96 px with camera overlay button (opens picker sheet: Camera / Gallery / Remove), centred name (serif h2), centred role chip + status `StampChip`, centred phone/email caption. This is the profile's "destination" block, so centring is intentional; everything below is left-aligned.
2. **`AppCard` "Personal details":** `AppTextField`s (Full name, Phone, City) + `AreaPicker` for area (saves via `update_my_profile`); full-width `Save changes` primary button aligned at card bottom. Labels mono.
3. **`AppCard` "Account status":** `LedgerRow`s with mono labels: Status (stamp), Role, Member since, Last updated; reason row if suspended/pending.
4. **`SectionHeader("PREFERENCES", "App & alerts")`:**
   - `AppCard` **Appearance:** `SegmentedTabs<AppThemePreference>` (System / Light / Dark) with icons, full width. Keep enum and labels.
   - `AppCard` **Notifications:** `SwitchListTile`s with title + caption, dividers inset; consistent 12-px vertical padding.
5. **`SectionHeader("MORE", "Help & info")`:** a single `AppCard` of `LedgerRow`s with chevrons: Saved addresses, Activity, Support, Help & FAQ, Privacy policy, Terms, (Admin review if allowlisted), Sign out (destructive style, rust, separated by a divider and confirmed via dialog).
6. Keep every testable widget type/string from `profile_screen_test.dart` (3 `AppTextField`s, `SegmentedControl<AppThemePreference>`, initials text, "CUSTOMER" chip) — `SegmentedTabs` should be the renamed/aliased `SegmentedControl` or tests updated in §9.

### 4.11 Admin console & Dev gallery (`admin_review_screen.dart`, `dev_gallery_screen.dart`)

- Admin: `PageHeader`, `SegmentedTabs` for Pending / Approved / Suspended, `AppCard` list rows with equal-width Approve (primary) / Suspend (outlined rust) buttons in a `Row` of `Expanded`s; confirmation dialogs via themed `dialogTheme`. Dev gallery is updated automatically by the widget restyle (it is the visual regression page — add the new components to it).

---

## 5. Exhaustive Islamabad areas

### 5.1 Why a flat 10-item list is wrong

`Areas.all` contains only 10 sectors (G-11, G-10, G-9, F-10, F-11, H-13, I-8, I-10, E-11, D-12) and is consumed by `AreaDropdown`, `saved_addresses_screen.dart` (`savedAddressAreas`) and the collector jobs filter (`collector_jobs_screen.dart:158`). Islamabad's population lives across CDA sectors and sub-sectors, private societies, commercial/core districts, and the ICT rural union councils/villages; the list also cannot be filtered quickly at a hundred+ entries.

### 5.2 Data model: a grouped, searchable constant dataset

Because the database stores `area` as free text (2–40 chars) with no area table, **no DB table is needed**. Define a typed dataset in `lib/core/config/areas.dart` (optionally split the data into `areas_data.dart` so the file stays reviewable):

```dart
class AreaGroup {
  const AreaGroup(this.id, this.label, this.hint, this.areas);
  final String id;      // 'sectors-f', 'societies', 'rural' ...
  final String label;   // 'Sectors — F & E', 'Housing societies', 'Rural & suburban'
  final String hint;    // one-line description shown under the group heading
  final List<AreaEntry> areas;
}

class AreaEntry {
  const AreaEntry(this.name, {this.keywords = const []});
  final String name;        // canonical stored value, e.g. 'G-11/3', 'Bani Gala'
  final List<String> keywords; // search aliases, e.g. ['g11', 'g-11/3', 'markaz']
}
```

- `Areas.groups` — the full list (target ≈ **280–320 entries**), and `Areas.all` becomes a derived flat list of names so existing `Areas.all` consumers keep compiling.
- Every entry has a unique canonical `name`; uniqueness enforced by a unit test. Search normalises case, hyphens and spaces (`"g11"` finds `G-11`, `"bhara"` finds `Bhara Kahu`).
- Length audit: the longest entry must be ≤ 40 chars, or the DB checks are widened (see §5.5).

### 5.3 `AreaPicker` UX (replaces `AreaDropdown` everywhere)

1. **Trigger** looks identical to an `AppTextField`/`AppDropdownField` (same height, border, mono label "Area" above, trailing chevron). Displays the selected area or placeholder "Select area".
2. Tapping opens a **modal bottom sheet** (60–90% height, rounded top, drag handle):
   - Pinned search field ("Search sector, society or village…").
   - When a query is typed: flat ranked result list (starts-with before contains, name before keyword), showing each result's group caption. Empty result → "Use '{query}'" custom option.
   - When idle: a compact row of group chips (Sectors, Societies, Towns & villages, Rural) + grouped list with sticky-ish group headings (mono kicker + count). Recently used areas (from `SharedPreferences`, max 3) shown first for returning users.
   - Tapping an entry selects and closes with haptic tap.
   - Bottom persistent row: **"Can't find your area? Add it manually"** → reveals a text field (2–40 chars, validated like the other fields) so any new locality is usable without an app update.
3. **Accessibility keeps working:** wrap the trigger in `Semantics(label: 'Area', ...)` and expose the selected value as the text, so `widgets_semantics_test.dart` semantics expectations ("Area", "G-11") remain satisfiable; update the test only if the widget type changes.
4. **Collector jobs filter:** a filter button showing "All areas" or the active area with a clear "×" → same sheet (no "All" entry in the sheet; clearing is via the × or a "Show all areas" row at the top of the sheet when opened from the filter). This replaces the `[null, ...Areas.all]` `ChoiceChip` row.

### 5.4 Draft dataset (to be verified against CDA/ICT sources during implementation)

The following is the **structure and coverage target**. Final names/spellings are verified during implementation; every entry is reviewable in `areas_data.dart`.

**Group A — CDA sectors** (~135 entries; parent sector plus numbered sub-sectors where they exist)

| Series | Entries |
|---|---|
| F | F-5, F-6, F-6/1–4, F-7, F-7/1–4, F-8, F-8/1–4, F-9, F-10, F-11 |
| E | E-7, E-7/1–4, E-8, E-8/1–4, E-9, E-10, E-11, E-11/1–4 |
| G | G-5, G-6, G-6/1–4, G-7, G-7/1–4, G-8, G-8/1–4, G-9, G-9/1–4, G-10, G-10/1–4, G-11, G-11/1–4, G-12, G-13, G-14, G-15, G-16 |
| H | H-8, H-9, H-9/1–4, H-10, H-11, H-11/1–4, H-12, H-13, H-14, H-15, H-16 |
| I | I-8, I-8/1–4, I-9, I-9/1–4, I-10, I-10/1–4, I-11, I-11/1–4, I-12, I-13, I-14, I-15, I-16, I-17, I-18 |
| D | D-10, D-11, D-12, D-12/1–4, D-13, D-14, D-15, D-16, D-17 |
| C (planned/limited) | C-12, C-13, C-14, C-15, C-16 |

**Group B — Core, commercial & institutional areas** (~20): Blue Area, Jinnah Avenue, Aabpara, Melody Market, Karachi Company (G-9 Markaz), Sitara Market (G-7), Peshawar Mor, Faizabad, I-9 Industrial Area, I-10 Industrial Area, Sabzi Mandi (I-11/4), Fruit & Vegetable Market, Diplomatic Enclave, Red Zone, Constitution Avenue, Secretariat, Golra Sharif, Tarnol, Sangjani, New Shakrial / Old Shakrial, Khanna.

**Group C — Housing societies & private schemes** (~50, draft): DHA Islamabad (Phases I–V, Sectors A–F), Bahria Town Islamabad (Phases 1–8, Safari Valley), Gulberg (Greens, Residencia, Heights, Civic Centre), Multi Gardens B-17, PWD Housing Scheme, Askari I–V + Askari Villas, Naval Anchorage, PAEC Employees Housing Society, Pakistan Town Phase 1 & 2, Kashmir Housing Society, Soan Gardens, Rawal Town, Garden City, Gulshan-e-Sehat, Al-Noor Garden, Jinnah Garden, Faisal Town, Margalla Town, Media Town, CBR Town, Police Foundation, Al-Haram City, Paradise City, Top City-1, Airport Enclave, New Airport Enclave, Gulzar-e-Hijri, Kuri Town, Kuri Road schemes, Barakahu schemes, Sohan Garden, Sheranwala Garden, Ideal Park, Al-Mustafa Town, Zaraj Housing Scheme, Mumtaz City (if inside ICT), Rawal Enclave, Prime Enclave, WAPDA Town, E-11/4 (Al-Noor/others), Engineers Town? (verify ICT boundary).

**Group D — Rural & suburban (ICT villages / union councils)** (~55, draft): Bhara Kahu, Malpur, Bani Gala, Tarlai Kalan, Tarlai Khurd, Sohan, Sohan Dehati, Kurri, Koral, Alipur, Jandala, Chirah, Shahdara, Phulgran, Kirpa, Rawat, Humak, Nilore, Tumair, Chattar, Jagiot, Maira Kalan, Mera Begwal, Pind Begwal, Tamma, Gokina, Kot Hathyal, Dhok Jilani, Noorpur Shahan, Saidpur, Losar Sharfu, Sihala, Sihala Khurd, Gagri, Kanyal, Kuri, Parital, Athal, Aiza, Nara Saidpur, Mohra Noor, Bhadana Kalan, Dakhner, Bagga, Malot, Brelvi, Chhappar, Sitara, Kachnar, Dhoke Paracha, plus any missing ICT revenue-estate villages found during the verification pass.

**Group E — "Other"** is not stored in the dataset; it is the manual-entry path in the picker.

> Verification task: cross-check Group C/D against a current ICT union council list and the CDA sector grid before merging; mark boundary-straddling localities (e.g. Mumtaz City, Engineers Town) only if they fall in Islamabad Capital Territory.

### 5.5 Database impact (one small migration)

Longest likely entry is ≤ 40 chars, but widen for safety and correct error copy:

`supabase/migrations/0016_area_length.sql` (numbering after avatar/catalogue migrations):
- Recreate `create_booking` (from `0006`/latest definition) and the saved-address create/update RPC and `update_my_profile` (from `0013`) with area length check `2..64` instead of `2..40`.
- `alter table public.saved_addresses drop constraint ...; add constraint ... check (char_length(btrim(area)) between 2 and 64);`
- No data backfill needed. Existing values remain valid.
- Update the client validators (`lib/core/validators/validators.dart` area rule) and any error strings to 64.

### 5.6 Tests for areas

- Unit: dataset has no duplicates, no empty names, max length ≤ 64, every group non-empty, `Areas.all` contains known anchors (G-11, F-10, Bani Gala, DHA Phase II, Bhara Kahu).
- Unit: search normalisation ("g11" → G-11; "bhara" → Bhara Kahu; "dha 2"/"phase 2" → DHA Phase II).
- Widget: `AreaPicker` opens, filters, selects a sector; manual "Other" entry validates; collector filter selects and clears.
- Update `widgets_semantics_test.dart`, `request_screen_test.dart`, `saved_addresses_test.dart`, `jobs_screen_test.dart` where they assume the dropdown/chips.

---

## 6. Exhaustive materials catalogue

### 6.1 Current constraints

- `public.materials` columns: `id, slug (unique), name, category, description, is_active, sort_order`. `category` check allows only `paper, plastic, metal, glass, e_waste` (`0003_materials_and_prices.sql:1`).
- `public.material_prices` holds per-kg price rows (`price_per_kg_paisa` between 100 and 100,000,000; one current row per material selected by the `material_current_prices` view, which **inner-joins** prices — a material with no price row is invisible).
- Seed (`seed.sql`, mirrored by `0010_catalogue_alignment.sql`) defines 8 active materials: newspaper, cardboard, plastic-bottles, hard-plastic, aluminium, iron-steel, glass-bottles, e-waste.
- Client: `categoryOptions` in `category_chips.dart` (All, Paper, Plastic, Metal, Glass, E-waste); `Material` model reads the view; there is no category enum on the client — category is a string, with icons/colours chosen in widgets.

### 6.2 Expanded category set

Keep the five existing category keys (zero churn for existing rows) and add five: `textile`, `rubber`, `battery`, `organic`, `construction`.

| Key | Label | Icon (Material) | Examples |
|---|---|---|---|
| `paper` | Paper & Cardboard | `description_outlined` | newspaper, cartons |
| `plastic` | Plastic | `recycling` | PET bottles, PVC pipe |
| `metal` | Metal | `hardware_outlined` | copper wire, iron |
| `glass` | Glass | `wine_bar_outlined` | bottles, broken glass |
| `e_waste` | E-waste | `memory_outlined` | PCBs, cables, phones |
| `textile` | Textile | `checkroom_outlined` | clothes, rags, tarpaulin |
| `rubber` | Rubber | `tire_repair` | tyres, tubes, mats |
| `battery` | Batteries | `battery_charging_full` | lead-acid, lithium-ion |
| `organic` | Organic & Wood | `compost` / `eco_outlined` | kitchen waste, cooking oil, timber |
| `construction` | Construction | `construction_outlined` | bricks, rubble, tiles |

**Safety note for the UI:** batteries (especially lithium-ion and lead-acid) are hazardous; the material description carries a handling note ("Keep intact, tape terminals, do not puncture") and the catalogue shows a warning `InfoNote` when a battery category is selected. Organic/cooking-oil rows note "sealed container".

### 6.3 Draft catalogue (~78 active materials)

Existing slugs are kept unchanged so their price history survives. Prices are **not invented in this plan**: every new material requires an operator-confirmed reference price (paisa/kg) at migration time, inserted with the same append-only pattern as `0010` (`insert into material_prices … where not exists`). `sort_order` is assigned by category block (paper 100–199, plastic 200–299, metal 300–399, glass 400–499, e_waste 500–599, textile 600–699, rubber 700–799, battery 800–899, organic 900–999, construction 1000–1099).

**Paper & Cardboard (9):** `newspaper`*, `cardboard`*, `office-paper` (white/office paper), `magazines-books`, `mixed-paper`, `paper-bags`, `tetra-pak` (cartons), `shredded-paper`, `pulp-trays` (egg/moulded trays).

**Plastic (12):** `plastic-bottles`* (PET), `hard-plastic`*, `hdpe-containers` (detergent/shampoo), `ldpe-film` (shopping bags, wraps), `pvc-pipe`, `pp-containers`, `plastic-caps`, `polystyrene` (Styrofoam), `plastic-furniture`, `plastic-drums`, `plastic-pallets`, `mixed-plastic`.

**Metal (14):** `aluminium`*, `iron-steel`*, `aluminium-cans`, `copper-wire`, `copper-pipe`, `brass`, `bronze`, `stainless-steel`, `tin-cans`, `galvanized-iron`, `cast-iron`, `lead`, `rebar`, `auto-scrap`, `radiators` (check count → 15; fine, adjust in implementation).

**Glass (5):** `glass-bottles`*, `glass-jars`, `broken-glass`, `sheet-glass` (window), `mirror-glass`.

**E-waste (11):** `e-waste`* (generic small electronics), `circuit-boards` (PCB), `cables-wires`, `mobile-phones`, `laptops-computers`, `monitors-screens`, `tv-sets`, `home-appliances`, `motors-transformers`, `printers-toner`, `ups-inverters`.

**Textile (8):** `cotton-rags` (old clothes), `denim`, `household-textiles` (bedsheets, curtains), `synthetic-fabric`, `jute-bags`, `tarpaulin`, `carpets-rugs`, `uniforms`? (skip; keep 7) — final list: cotton-rags, denim, household-textiles, synthetic-fabric, jute-bags, tarpaulin, carpets-rugs.

**Rubber (5):** `tyres`, `tyre-tubes`, `rubber-mats`, `footwear`, `rubber-hose`.

**Battery (4):** `lead-acid-battery`, `ups-battery`, `lithium-ion-battery`, `dry-cell-battery`.

**Organic & Wood (6):** `kitchen-waste`, `garden-waste`, `used-cooking-oil`, `timber` (pallets, furniture wood), `sawdust`, `plywood-mdf`.

**Construction (4):** `bricks`, `concrete-rubble`, `ceramic-tiles`, `marble-offcuts`.

`*` = existing material, unchanged slug/name/category/description; only `sort_order` may be normalised.

Each row gets a one-line description in the same voice as existing seeds (what it is + condition: "Clean, dry, flattened", "Keep intact, do not puncture").

### 6.4 Migration `supabase/migrations/0015_catalogue_expansion.sql`

1. **Replace the category check constraint.**
   ```sql
   alter table public.materials drop constraint materials_category_check;
   alter table public.materials
     add constraint materials_category_check
     check (category in ('paper','plastic','metal','glass','e_waste',
                         'textile','rubber','battery','organic','construction'));
   ```
   (Confirm the auto-generated constraint name with `\d materials` before writing the migration.)
2. **Upsert all materials** (`insert … on conflict (slug) do update set name, category, description, is_active = true, sort_order`), keeping the 8 existing ones and adding the ~70 new ones.
3. **Append one reference price per new material** (`insert into material_prices (material_id, price_per_kg_paisa) select … where not exists`), with prices supplied as a `values` list reviewed by the operator. Existing materials' prices are untouched. Without this step new materials will not appear in `material_current_prices`.
4. **Do not deactivate the old 8.** (Unlike `0010`, which retired draft copper.)
5. **Update `supabase/seed.sql`** to the same expanded set so a fresh database matches the migrated one. Keep `supabase/tests/security_audit.sql` passing.
6. **Grant/RLS unchanged** — the view and read policies already cover new rows.

Rollback: prices are append-only; to undo, set new slugs `is_active = false` and restore the old constraint after deleting/retiring the new categories (documented in the migration header, not executed automatically).

### 6.5 Client changes for the catalogue

- `catalog_screen.dart` → sort options unchanged in labels; "Listed order" now means category-block `sort_order` (predictable grouping).
- `category_chips.dart` → extend `categoryOptions` to 10 categories in the order of §6.2; add a shared `categoryIcon(String key)` / `categoryLabel(String key)` helper (new `lib/features/catalog/presentation/widgets/category_meta.dart`) so catalogue rows, material detail, estimate and home strip show the same icon/label per category. Unknown category keys fall back to a neutral icon/label.
- Catalogue list grouped by category in "All" view; search matches name, category label and description keywords.
- Home `_PriceStrip` shows a curated mix across categories (e.g. first item of each category) rather than the first 5 by sort order, so the home strip reflects the breadth.
- Estimate material picker: searchable bottom sheet grouped by category with selected material chips (replaces any long dropdown).
- Battery and organic handling notes surfaced as `InfoNote`s (see §6.2).

### 6.6 Tests for materials

- Unit: category metadata covers every `categoryOptions` value; unknown key falls back.
- Widget: catalogue lists categories, filters by a new category (e.g. Textile), search finds "copper wire", empty state on no match; sort sheet changes order.
- Fakes/tests that assume 8 materials: `fake_repositories.dart` defaults and any `hasLength(8)`/exact-count assertions (audit in §9).
- DB: `security_audit.sql` re-run against the migrated schema; manual check that every active material has a current price row (`select count(*) from materials m where not exists (select 1 from material_prices p where p.material_id = m.id)` → 0).

---

## 7. Profile picture feature

### 7.1 What exists today

- `profiles` (`0002`, extended by later migrations): `id, role, full_name, phone, city, area, account_status, status_reason, status_updated_at, approved_at, deletion_requested_at, created_at` — **no avatar fields**.
- `Profile` model (`lib/domain/models/profile.dart`) mirrors those fields; `ProfileRepository` exposes `fetchMyProfile`, `updateMyProfile(...)`, `watchMyProfile`, `signOut`. `SupabaseProfileRepository` implements them; `FakeProfileRepository` in `test/fakes/fake_repositories.dart`.
- No `image_picker` dependency, no Storage usage anywhere in the app; `supabase_flutter ^2.18.3` already includes the Storage client API (`Supabase.instance.client.storage`).
- Profile screen shows a 72–80 px initials circle ("SK"/"AK").

### 7.2 Database & storage: `supabase/migrations/0014_profile_avatars.sql`

1. **Columns**
   ```sql
   alter table public.profiles
     add column if not exists avatar_path text,
     add column if not exists avatar_updated_at timestamptz;
   ```
   `avatar_path` is the object key inside the `avatars` bucket; NULL means "use initials". Column grants inherit the existing table-level `select` grant; verify with `\dp public.profiles` and add `grant select (avatar_path, avatar_updated_at)` only if grants are column-level.
2. **Bucket** (private, size-limited, image types only):
   ```sql
   insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
   values ('avatars', 'avatars', false, 2097152,
           array['image/jpeg','image/png','image/webp'])
   on conflict (id) do update
     set public = excluded.public,
         file_size_limit = excluded.file_size_limit,
         allowed_mime_types = excluded.allowed_mime_types;
   ```
3. **Storage RLS on `storage.objects`** (bucket `avatars`):
   - `insert`: `bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text`
   - `update` / `delete`: same owner-folder condition
   - `select`: `bucket_id = 'avatars' and auth.role() = 'authenticated'` (avatars are non-sensitive; any signed-in user can render them; bucket is private so only signed URLs work)
   Path convention: `{auth.uid()}/avatar-{unix_ms}.jpg` — timestamp in the name busts CDN/image cache when a new picture is uploaded.
4. **RPCs** (SECURITY DEFINER, `set search_path = ''`, grant execute to `authenticated`, revoke from `anon`; follow the validation/exception style of `0012`/`0013`):
   - `public.set_my_avatar(p_path text) returns void` — raises if `auth.uid()` is null, `p_path` is empty/NULL, length > 200, does not start with `auth.uid()::text || '/'`, or contains `'..'`; updates `profiles.avatar_path = p_path, avatar_updated_at = now()` for `id = auth.uid()`.
   - `public.clear_my_avatar() returns void` — sets both columns to NULL for the caller.
   - Optional: a trigger/check that the referenced object exists is **not** added (keeps RPC cheap); the client uploads first, then calls the RPC, and rolls back by deleting the object if the RPC fails.
5. **`delete_my_account`-style RPCs / admin review** — check whether any RPC returns `profiles` row via `to_jsonb`/explicit columns (e.g. `list_profiles_for_admin`, `update_my_profile` return type). If so, they continue to compile; the client just reads the new columns from the normal `select`. No change required unless a view lists columns explicitly.
6. **Seed / security audit** — add avatar column checks to `supabase/tests/security_audit.sql` (anon cannot execute the new RPCs; storage policies exist).

### 7.3 Flutter implementation

**Dependency:** add `image_picker: ^1.1.2` to `pubspec.yaml`. No Android manifest permissions needed for gallery (Photo Picker) or camera (system intent) on minSdk used by the project; verify manifest merger output. `image_picker` on Android returns a cached file; read bytes with `XFile.readAsBytes()`.

**Model / repository**
- `Profile`: add `final String? avatarPath;` (parsed from `avatar_path`), and optionally `final DateTime? avatarUpdatedAt;`. Add `copyWith` support. Update `Profile.fromMap`, `FakeProfileRepository`, and any fixtures in tests (`test/**` constructors).
- `ProfileRepository`:
  ```dart
  Future<void> uploadAvatar({required Uint8List bytes, required String contentType});
  Future<void> removeAvatar();
  ```
  `SupabaseProfileRepository.uploadAvatar`:
  1. `uid = client.auth.currentUser!.id`; path `'$uid/avatar-${DateTime.now().millisecondsSinceEpoch}.jpg'`.
  2. `client.storage.from('avatars').uploadBinary(path, bytes, fileOptions: const FileOptions(contentType: 'image/jpeg', cacheControl: '3600', upsert: false))`.
  3. `client.rpc('set_my_avatar', params: {'p_path': path})`.
  4. Best-effort delete of the previous `avatar_path` object (if any) — failure ignored.
  On step 3 failure: best-effort delete the just-uploaded object and rethrow a mapped `AppFailure`.
  `removeAvatar`: call `clear_my_avatar()` RPC, then best-effort delete the old object.
- **Avatar URL:** new `avatarUrlProvider` (FutureProvider.family or autoDispose provider keyed by `avatarPath`) that calls `client.storage.from('avatars').createSignedUrl(path, 3600)` and caches the result; invalidated on upload/remove and on profile refresh. Returns `null` on error so the widget falls back to initials.

**Shared widget: `ProfileAvatar`** (in `lib/core/widgets/data.dart`)
- Props: `url` (nullable), `initials` (computed by helper `initialsFor(fullName)` — first letters of first and last words, uppercase, max 2; "Sajidullah Khan" → "SK", "Ali Khan" → "AK", single name → first two letters), `size` (32/48/72/96), `onTap`, `editing` (shows camera badge), `semanticLabel`.
- Renders `ClipOval` with `Image.network(url, fit: cover, errorBuilder: fallback)`; while loading shows initials on `leafSoft` disc; fallback = initials in `forest` on `leafSoft` with `AppTypography.title` scaled to size. No layout jump: all states are the same sized circle.
- Used on: Profile header (96 px, camera badge), Home header (48 px, tap → Profile), Booking detail (counterparty row if shown), Admin review rows (32 px).

**Profile screen flow**
- Identity header gets the avatar; tapping the avatar (or a small "Change photo" caption link under the name) opens a modal bottom sheet with three `ListRow` actions: **Take photo** (camera icon), **Choose from gallery** (photo library icon), **Remove photo** (only when an avatar exists; rust text, confirm dialog) + Cancel.
- `_pickAvatar(ImageSource)`:
  1. `ImagePicker().pickImage(source: source, maxWidth: 1024, maxHeight: 1024, imageQuality: 82, requestFullMetadata: false)`.
  2. If null → no-op. Read bytes; guard `bytes.length ≤ 2 MB` (show `StatusBanner(error)` "Image is too large" — maxWidth/quality should normally prevent this).
  3. Set controller state `uploading` → avatar shows a small progress overlay; disable the sheet/camera badge.
  4. `await repository.uploadAvatar(bytes: bytes, contentType: 'image/jpeg')`; then `ref.invalidate(avatarUrlProvider)` and refresh profile.
  5. On `AppFailure`: `StatusBanner(tone: error)` with the mapped message; previous avatar stays.
  6. Permission denied / picker exception (`PlatformException`): friendly banner "Allow photo access in system settings to change your picture", no crash.
- **Controller:** `AvatarController` (Riverpod `AsyncNotifier`/`AutoDisposeNotifier` in `lib/features/profile/application/`) with `upload(bytes)` / `remove()`; keeps UI logic testable without the picker plugin. The picker call itself is isolated behind a `Future<Uint8List?> Function(ImageSource)` injected for tests.
- **Tests (no plugin in unit tests):** fake picker returns fixed bytes; fake repository records `uploadAvatar`/`removeAvatar`; widget tests for `ProfileAvatar` (initials fallback, "AK" preserved), the sheet actions, error banner on failure, remove path, and that non-image states show initials. Note `profile_screen_test.dart` currently expects initials text for the default profile; keep that behaviour when `avatarPath == null`.

### 7.4 Privacy and safety

- Only the owner can write/delete objects in their folder (storage RLS) and only the owner can change their `avatar_path` (RPC checks `auth.uid()`).
- Bucket is private; URLs are short-lived signed URLs; no public URL is ever written into `profiles`.
- Client re-encodes to JPEG with `imageQuality` and bounded dimensions, so EXIF-heavy camera originals are not uploaded as-is; `requestFullMetadata: false` avoids extra iOS metadata (Android unaffected).
- Removing the photo sets columns to NULL and deletes the object best-effort; deleting the account (existing flow) — check whether account deletion removes storage objects; if not, note as a follow-up cleanup item.

---

## 8. Logo, launcher icon, splash and in-app branding

### 8.1 Source asset

`Logo - SmartKabari.png` — 1254×1254, 32-bit ARGB, transparent corners; a rounded-square green tile (`#058A3A` → `#033A1A`/`#002010`) containing phone + recycling arrows + scrap bag + truck + Islamabad skyline and the wordmark "SmartKabari" with tagline "Turn Your Waste into Value". Sampled colours: forest `#033A1A`, greens `#058A3A`, `#20AA3B`, `#128309`, lime `#78CA10`, pale mint `#F0FCEC`.

### 8.2 Derived brand assets (generated by a checked-in script)

Create `tools/generate_brand_assets.py` (Python; Pillow, installed with `py -m pip install pillow` if missing, or System.Drawing fallback) that produces from the single source PNG:

| Asset | Notes |
|---|---|
| `assets/brand/logo_full.png` (512×512) + `logo_full_1024.png` | Downscaled full logo with transparency, for Welcome/onboarding hero |
| `assets/brand/logo_emblem.png` (512×512) | Emblem only (phone/recycling/bag/truck/skyline block, cropped above the wordmark, transparent background) |
| `android/.../mipmap-mdpi..xxxhdpi/ic_launcher.png` | **Legacy**: full rounded-square logo at 48/72/96/144/192 px |
| `android/.../mipmap-mdpi..xxxhdpi/ic_launcher_foreground.png` | **Adaptive foreground**: emblem only, drawn inside the 66/108 safe zone (mdpi 108 → xxxhdpi 432 px canvas), generous transparent padding |
| `android/.../mipmap-anydpi-v26/ic_launcher.xml` | `background @color/ic_launcher_background` (= `#033A1A`), `foreground @mipmap/ic_launcher_foreground`, optional `<monochrome>` using the emblem alpha for Android 13 themed icons |
| `android/.../drawable*/launch_background.xml` + `drawable/ic_splash_logo.png` | Light splash: window background `#F5F1E7` with centred emblem (~120 dp); night variant `drawable-night/ic_splash_logo.png` on `#0E130F` (or keep emblem on forest tile so one asset works in both) |
| `android/.../values/colors.xml`, `values-night/colors.xml` | `ic_launcher_background` forest `#033A1A`; `splash_background` light/dark |
| Android 12+ splash (`values-v31/styles.xml` or theme parent `Theme.SplashScreen` attributes) | `windowSplashScreenBackground`, `windowSplashScreenAnimatedIcon` = emblem, `postSplashScreenTheme` = existing `NormalTheme`; add only if the project's compile/target SDK is 31+ (it is) and the existing styles file allows it |

The cropping coordinates for "emblem only" are found once by inspecting the logo's alpha/content bounds (the wordmark sits in the lower band); the script records them as constants so re-runs are reproducible. `pubspec.yaml` gains `assets/brand/`.

### 8.3 In-app `BrandMark` widget (in `lib/core/widgets/data.dart`)

- `BrandMark.emblem({double size = 96})` → `Image.asset('assets/brand/logo_emblem.png')` with optional rounded forest tile behind it (`#033A1A`, radius 22%) for places where the emblem sits on paper.
- `BrandMark.hero()` → centred column: `Image.asset('assets/brand/logo_full.png')` at 160–200 px (the logo already contains the tile, wordmark and tagline) — used on **Welcome**; optionally on **Walkthrough** final step.
- `BrandMark.wordmark()` → emblem 40 px + "SmartKabari" in Fraunces + tagline in caption — used in the centred header of Login/Sign-up/Verify/Forgot/Reset/Pending/Suspended (crisper than shrinking the full logo).
- Usage map: Welcome (hero), Login/Sign-up/Verify/Forgot/Reset/Pending/Suspended (wordmark centred), Profile identity card optional small emblem, Dev gallery brand section, empty/error states keep icon discs (not the logo — avoids brand noise).

### 8.4 Palette sync

`app_colors.dart` tokens (§2.1) take their greens from the logo samples; `values/colors.xml` `ic_launcher_background` = `#033A1A`; `values-night` splash background `#0E130F`. No other Android theme colour changes.

### 8.5 Verification

- Script output dimensions asserted (each mipmap exact px; alpha present; corners transparent for legacy/foreground).
- `flutter pub get` then `flutter build apk --debug` compiles; inspect generated APK resources (`aapt dump badging build/app/outputs/flutter-apk/app-debug.apk | findstr icon`) or unzip the APK to confirm `res/mipmap-*/ic_launcher*`.
- On device/emulator: launcher icon on home screen and in app switcher; splash on cold start in light and dark; Welcome and Login screens show the brand mark.
- `flutter test` for `BrandMark` asset loading (widget test with `pumpWidget` and asset actually resolvable — `flutter test` loads declared assets).

---

## 9. Copy, consistency and cross-cutting fixes

| Item | Where | Fix |
|---|---|---|
| "two-hour window" vs 3-hour slots | `walkthrough_screen.dart` copy | Reword to "a three-hour pickup window (9 am–12 pm, 12–3 pm or 3–6 pm)" or simply "pick a time slot that suits you". Search the repo for "two-hour"/"2-hour" before merging. |
| Middle dot / dash / special glyphs | Strings across app | Keep existing typography characters (already used elsewhere), but ensure reports' mangled console output is not a source issue. No change needed. |
| Mono label on read-only rows | `LedgerRow` callers | Use `AppTypography.label` for labels consistently. |
| Duplicate totals | Earnings screen | Single hero total (see §4.9). |
| Raw `DropdownButton` / `DropdownButtonFormField` | `catalog_screen.dart`, any others | Replace with `AppDropdownField` / sort sheet. Keep a `DropdownButtonFormField<String>` inside `AreaDropdown` if semantics tests depend on it, or update the test. |
| Raw `OutlinedButton` / `ChoiceChip` | `customer_home_screen.dart`, `collector_jobs_screen.dart`, `pickups_screen.dart`, etc. | Replace with library components (`ActionTile`, `FilterChipRow`, `SegmentedTabs`). A grep audit (`OutlinedButton`, `ElevatedButton`, `ChoiceChip`, `DropdownButton`, `BoxDecoration(`) is a phase gate. |
| "Book a pickup" vs "Request pickup" | Home quick action vs request screen | Keep both but make the relationship clear: quick action label "Book a pickup" navigates to the request screen titled "Request a pickup"; no third synonym. |
| Refresh-time strings | Catalogue ("Price list refreshed 12 d ago"), material cards ("updated X d ago") | One formatter (`relativeDayLabel`) used in one place per screen: caption under search, or subtitle; never both. |
| Haptics / reduced motion | Existing helpers | Keep; new tiles/segments call `AppHaptics.tap()`. |
| Offline banner | `offline_banner.dart` | Restyle to token set; same semantics. |
| Status colours | `StampChip`, `StatusBanner`, booking status tokens | Single mapping of booking/account status → colour/icon in one helper (`statusVisual(status)`), used everywhere a status is shown. |

---

## 10. Test impact and update plan

Baseline: **36 test files / 288 tests** pass on `main`. UI tests locate widgets by text or type, so every phase updates tests alongside code and the final gate is `dart format --output=none --set-exit-if-changed lib test`, `flutter analyze`, `flutter test`.

### 10.1 Tests expected to need changes

| Test file | Why | Required update |
|---|---|---|
| `test/core/widgets_semantics_test.dart` | `AreaDropdown` type/semantics, now `AreaPicker`/`AppDropdownField`; may assert text labels | Keep `Semantics(label: 'Area')` + selected value text; update to pump the new trigger; add a picker-sheet test |
| `test/features/profile/profile_screen_test.dart` | Expects initials text, `CUSTOMER`, 3 `AppTextField`s, `SegmentedControl<AppThemePreference>` | Keep initials + chip text + 3 text fields; keep `SegmentedControl` class name (or update generic type in test); add avatar sheet/upload/remove tests with fake picker |
| `test/features/catalog/catalog_screen_test.dart` | "Listed order" dropdown, `MaterialRow`, category chips | Keep `CatalogSort.labels` and `MaterialRow` type; open sort sheet instead of tapping dropdown; add new category filter + search tests |
| `test/features/collector/jobs_screen_test.dart` | Area filter `ChoiceChip` row ("All", "G-11") | Filter button + `AreaPicker` sheet selection + clear |
| `test/features/request/request_screen_test.dart`, `test/features/addresses/saved_addresses_test.dart` | `AreaDropdown` interaction and saved-area choices | Use `AreaPicker` flow (open sheet → search → tap) |
| `test/features/home/home_screen_test.dart`, `test/features/pickups/pickups_screen_test.dart` | "Estimate value", "Quick actions" text, structure | Keep visible labels tested; adjust finders for `ActionTile`/`ActionGrid`; avoid asserting tree shape where unnecessary |
| `test/features/auth/*` (`auth_screens_test.dart`, `login_error_feedback_test.dart`, …) | Centred headers/brand mark may change widget counts | Update only finders that break; keep error-string expectations |
| `test/features/collector/earnings_test.dart`, `active_jobs_test.dart` | Layout changes; summary cards removed | Update to find segmented periods + hero total + payout rows with right-aligned amounts |
| `test/fakes/fake_repositories.dart` | `Profile` constructor gains `avatarPath`; repository gains avatar methods; material defaults | Add fields/methods with no-op defaults so all existing fakes compile; default materials may stay 8 or adopt a small sample |
| Any test with exact counts (e.g. `findsNWidgets`, `hasLength(8)`) | Materials/areas counts change | Audit with grep for `hasLength`, `findsNWidgets`, `'G-11'`, `'Listed order'`, `'All'` |

### 10.2 New tests to add

- `test/core/theme_test.dart` — key component themes exist in light and dark; `hardShadow` differs by brightness; tokens not null; `KraftColors` covers every `AppColors` semantic name.
- `test/core/widgets_layout_test.dart` — `ActionGrid` produces equal-size tiles (RenderBox sizes equal) for 4 and 6 tiles; buttons in a row equal height; `ActionTile` no overflow at 320 px width with longest label.
- `test/core/config/areas_test.dart` — dataset uniqueness, max length, group non-emptiness, search normalisation.
- `test/core/widgets/area_picker_test.dart` — sheet search, group filter, selection, manual "Other" entry validation.
- `test/features/catalog/category_meta_test.dart` — every category option has icon/label; unknown key fallback.
- `test/features/profile/avatar_test.dart` — `ProfileAvatar` initials fallback/image/error fallback; controller upload/remove success + failure; sheet actions.
- `test/brand_assets_test.dart` — `assets/brand/logo_full.png` and `logo_emblem.png` are declared and decodable.
- Optional widget golden tests (`matchesGoldenFile`) for `AppCard`, `ActionGrid`, `ProfileAvatar`, catalogue row — only if the team wants to maintain goldens; otherwise size-based assertions.

### 10.3 Non-test checks

- Static audit grep for raw styling in `lib/features/**` (see §9) after each phase.
- `supabase db reset` / migration apply + `supabase/tests/security_audit.sql` on a local or staging database for `0014`, `0015`, `0016`; verify every active material has a price row.
- Manual/device pass for visuals: launcher icon, splash, light/dark on Home, Catalogue, Profile, Earnings, Request, Login.

---

## 11. Phased implementation plan

Each phase ends with a green `flutter analyze` + `flutter test` and a reviewable diff. Phases 1–2 are the foundation and should land before screen work.

### Phase 0 — Decisions & groundwork (0.5 day)
- Confirm open decisions (§11.1) with the user.
- Create branch `feat/ui-redesign` from `main` (leave the uncommitted report files alone; commit the plan itself if wanted).
- Install Pillow for the asset script; verify `image_picker` version resolves with the current SDK.

### Phase 1 — Design system foundation (2–3 days)
- Extend `app_colors.dart` (logo palette + dark parity), `app_tokens.dart` (layout/control/radius tokens, brightness-aware shadow), `app_typography.dart`.
- Fill `app_theme.dart` component themes.
- Refactor `widgets.dart` into the folder layout with barrel export; add `PageHeader`, `AppCard`, `ActionTile`, `ActionGrid`, `FilterChipRow`, `AppDropdownField`, `BrandMark`, `ProfileAvatar` (placeholder url/initials only), restyle existing widgets; rename/alias `SegmentedControl` → `SegmentedTabs` while keeping the old name exported if it reduces churn.
- Delete `_QuickChip`/`_RoleOption`/any bespoke button styles still in features (or mark for Phase 3).
- Tests: `theme_test.dart`, `widgets_layout_test.dart`; existing suite green.
- **Milestone:** widget showcase (`DevGalleryScreen`) renders the new component set in light and dark; manual screenshot of it.

### Phase 2 — Areas dataset & picker (1–2 days, partly parallel with Phase 1)
- Build `areas_data.dart` (~280–320 entries in groups), `Areas.groups`, `Areas.all`, search helper, unit tests.
- Build `AreaPicker` sheet + `AreaPickerField` trigger; `Semantics(label: 'Area')`; recently-used store.
- Migration `0016_area_length.sql` (64-char limit in RPCs/constraints); update client validator.
- Replace usages: `request_screen.dart`, `saved_addresses_screen.dart`, `collector_jobs_screen.dart`; keep `AreaDropdown` as a deprecated wrapper if needed for compatibility during the phase.
- Update affected tests.

### Phase 3 — Screen redesigns (4–5 days, in this order)
1. Auth & onboarding (+ brand mark) — `AuthScaffold`, centred headers, role chooser, walkthrough copy fix, logo placement.
2. Home — header with avatar, hero card, 2×3 `ActionGrid`, rates strip, trust grid, recent activity.
3. Catalogue & material detail + `category_meta.dart` (client-side category additions prepared for the migration).
4. Estimate & Request (slot picker equal cells, grouped cards, sticky summary).
5. Pickups, Booking detail, Receipt.
6. Saved addresses, Activity, Support/Help/Legal.
7. Collector: Jobs (area filter), Job detail, Active jobs, Weigh, Earnings.
8. Profile (identity header + avatar hook + grouped cards + preferences + more) + Admin review + Dev gallery refresh.
- After each sub-step: update its tests, run the file's tests, run the formatter/analyzer.

### Phase 4 — Materials expansion (1–2 days)
- Migration `0015_catalogue_expansion.sql` (constraint, ~70 upserts, prices list) + `seed.sql` update; operator reviews prices.
- Extend `categoryOptions` to 10 categories, catalogue grouping/search/sort sheet already in place from Phase 3, home strip mix, estimate picker sheet, battery/organic notes.
- DB verification (every active material priced); tests for new categories/search.

### Phase 5 — Profile pictures (2 days)
- Migration `0014_profile_avatars.sql` (columns, bucket, storage policies, RPCs, audit additions).
- `Profile`/repository/fakes updates; `image_picker` dependency; `AvatarController`; signed URL provider; wire `ProfileAvatar` in Profile/Home; picker sheet; permission/error handling.
- Tests (`avatar_test.dart`, profile widget tests); storage policy check with a manual/automated test using two users if a test project is available.

### Phase 6 — Launcher icon, splash & assets (0.5–1 day)
- Run `tools/generate_brand_assets.py`; commit PNGs/XML/colour changes; `assets/brand/` in pubspec; wire `BrandMark` if not done in Phase 3.
- Build APK, inspect resources, device check icon + splash.

### Phase 7 — Final polish & documentation (1 day)
- Raw-style grep audit, accessibility labels, light/dark pass on every screen (device/emulator if available, otherwise widget renders), overflow checks at 320 px and large text scale (1.3×).
- Refresh `docs/PROJECT_REPORT.md` / `.docx` facts affected (area count, materials count, new migration list, new dependencies, test count, screenshots) — separate explicit step.
- Full `dart format`, `flutter analyze`, `flutter test`; update tag/version if releasing (e.g. `1.2.0+3`).

**Total estimate:** ~12–16 working days for one developer; Phases 2/4/5 are independent enough for parallel work by two people.

### 11.1 Open decisions for the user

| # | Decision | Recommended |
|---|---|---|
| 1 | Keep the Kraft Ledger identity (paper/serif/mono) and re-anchor greens to the logo, or go for a completely different visual style? | Keep identity, apply §2 system |
| 2 | Home quick actions: 2×3 grid including Activity (6 tiles) vs 5 tiles with Support full-width? | 2×3 grid (6 equal tiles) |
| 3 | Trust strip: 3-column equal grid inside one card vs 3 `ListRow`s? | 3-column grid |
| 4 | Areas: allow manual "Other" entry (free text) in addition to the dataset? | Yes (DB already accepts free text) |
| 5 | New material categories: approve `textile, rubber, battery, organic, construction`? | Yes (10 categories total) |
| 6 | Reference prices for the ~70 new materials: will you/operator supply a price list, or should I seed placeholder prices clearly marked for review? | Operator-reviewed list before migration |
| 7 | Avatar storage: private bucket + signed URLs (recommended) vs public bucket? | Private + signed URLs |
| 8 | Icon generation via a checked-in Python script (Pillow) vs adding `flutter_launcher_icons` as a dev dependency? | Checked-in script, no new dev dependency |
| 9 | Commit the report files and this plan before starting implementation? | Commit report + plan first on a branch |
| 10 | Version bump for the redesign (`1.2.0+3`)? | Yes, on release |

### 11.2 Risks and mitigations

| Risk | Mitigation |
|---|---|
| Large test churn (label-sensitive widget tests) | Update tests in the same sub-step as each screen; keep stable strings; keep class names (`SegmentedControl`, `MaterialRow`, `CatalogSort`) where practical |
| Area dataset inaccuracies (spellings, ICT boundary) | Mark as draft; verify against CDA/ICT list; allow manual "Other" entry so no one is blocked; unit test uniqueness/aliases |
| Material prices wrong or missing | Do not auto-invent; operator review; SQL check that every active material has a price; append-only history preserved |
| Migration ordering/number conflicts on live project | Apply in order 0014 → 0015 → 0016 only after local reset test; migrations are additive; confirm constraint name before drop |
| Storage RLS misconfiguration | Explicit owner-folder policies; audit SQL; test with two accounts in staging; signed URL failure falls back to initials |
| Image upload failures on some devices/cameras | `image_picker` with `maxWidth/maxHeight/imageQuality`, byte-size guard, mapped errors, plugin isolated behind injectable picker for tests |
| Visual regressions with no device available here | Widget size/overflow tests, Dev gallery, light/dark render tests; final device pass checklist for the user |
| Report becomes stale | Phase 7 explicitly refreshes report facts after code lands |
| Scope creep | Non-goals in §1.4; open decisions recorded above |

### 11.3 Acceptance checklist (definition of done)

- [ ] No feature screen hand-styles a primary/secondary button, chip, card or dropdown; grep audit clean.
- [ ] Every multi-control group uses equal sizes (`Row`+`Expanded` / `ActionGrid`); no orphan tiles.
- [ ] Auth/onboarding/empty/error screens are centred; scannable lists/forms are left-aligned; one page gutter everywhere.
- [ ] Login shows the centred brand mark; Welcome shows the logo; launcher icon and splash use the logo-derived assets.
- [ ] Light and dark themes show no missing-colour artefacts; primary button shadow correct in both.
- [ ] Sections are visibly separated (cards + 32-px section gaps), verified on Home, Profile, Earnings, Catalogue, Request.
- [ ] Area picker covers sectors (incl. sub-sectors), societies, commercial/core and rural localities; search + manual "Other" work; collector filter uses it.
- [ ] Catalogue has 10 categories and ~78 active materials, each with a price row, grouped + searchable; home strip spans categories.
- [ ] Profile picture: pick from camera/gallery, upload, display everywhere `ProfileAvatar` is used, remove, errors handled; RLS restricts writes to owner.
- [ ] Walkthrough no longer says "two-hour window".
- [ ] `dart format` clean, `flutter analyze` clean, `flutter test` green (existing + new tests), DB migrations apply cleanly on a reset database and `security_audit.sql` passes.
- [ ] Report facts refreshed; device visual pass recorded (screenshots) where hardware is available.

---

## Appendix A — File touch map

| Area | Files |
|---|---|
| Theme | `lib/core/theme/app_colors.dart`, `app_tokens.dart`, `app_typography.dart`, `app_theme.dart` |
| Shared widgets | `lib/core/widgets/widgets.dart` (barrel) + `scaffold.dart`, `controls.dart`, `inputs.dart`, `surfaces.dart`, `feedback.dart`, `data.dart`, `offline_banner.dart` |
| Areas | `lib/core/config/areas.dart` (+ `areas_data.dart`), `lib/core/validators/validators.dart`, `widgets.dart` (`AreaDropdown` removal/replacement) |
| Screens | `lib/features/{auth,onboarding,home,catalog,estimate,request,pickups,booking,addresses,notifications,support,collector,profile,admin,gallery}/presentation/**` |
| Catalogue meta | `lib/features/catalog/presentation/widgets/{category_chips.dart,category_meta.dart,material_row.dart}`, `catalog_screen.dart` |
| Profile/avatar | `lib/domain/models/profile.dart`, `lib/domain/repositories/profile_repository.dart`, `lib/data/supabase/supabase_profile_repository.dart`, `lib/features/profile/presentation/profile_screen.dart`, `lib/features/profile/application/avatar_controller.dart` (new), `lib/core/widgets/data.dart` (`ProfileAvatar`) |
| Brand | `assets/brand/*`, `pubspec.yaml`, `tools/generate_brand_assets.py`, `android/app/src/main/res/**`, `lib/core/widgets/data.dart` (`BrandMark`) |
| DB | `supabase/migrations/0014_profile_avatars.sql`, `0015_catalogue_expansion.sql`, `0016_area_length.sql`, `supabase/seed.sql`, `supabase/tests/security_audit.sql` |
| Tests | `test/core/*` (theme, layout, areas, picker, brand), `test/features/profile/avatar_test.dart`, updated feature tests, `test/fakes/fake_repositories.dart` |
| Docs | this plan; `docs/PROJECT_REPORT.md` / `.docx` refreshed in Phase 7 |

## Appendix B — New/changed dependency summary

- `image_picker` (runtime, for avatar selection) — only new runtime dependency.
- Python Pillow (build-time only, not shipped) for `tools/generate_brand_assets.py`.
- No new state-management, routing or storage packages.

