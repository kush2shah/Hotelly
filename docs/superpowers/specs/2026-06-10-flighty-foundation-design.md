# Hotelly Foundation Pass — Map-First Redesign

**Date:** 2026-06-10
**Status:** Approved
**Scope:** One implementation pass. No external integrations (email/calendar import, notifications, widgets, real brand logos, expanded brand database are explicitly out of scope and belong to later passes).

## Goal

Turn Hotelly from a basic hotel logger into an app that structurally looks and feels like Flighty for hotel stays: a map-first home, a real stay timeline with nights tracking, and a passport-style stats screen — plus the code-health fixes needed to build on it safely.

## Decisions Already Made

- **Scope:** Flighty-foundation pass (data model, app shape, map, passport, code health). Not polish-only, not full parity.
- **Migration:** None. App is in development; a fresh local store is acceptable. The existing silent-delete migration fallback is removed.
- **App shape:** Map-first home with a persistent bottom sheet (chosen over tab bar and single dashboard).
- **Platform:** iOS 26+ (the codebase already uses the iOS 26 `MKMapItem.address` API).

## Architecture

### App shape

The root screen is a full-screen MapKit map showing every logged stay as a brand-colored pin. A persistent bottom sheet holds the stays timeline.

- The sheet uses native SwiftUI `.sheet` with `presentationDetents` (collapsed ~80pt / `.medium` / `.large`), `.presentationBackgroundInteraction(.enabled(upThrough: .medium))`, and `.interactiveDismissDisabled(true)`. No custom gesture code.
- The sheet contains its own `NavigationStack`; stay detail pushes within it.
- Overlaid on the map (top trailing): a Passport button and a Settings button (Settings can remain a stub screen this pass, replacing the current dead TODO gear button).
- Tapping a map pin or a timeline row opens that stay's detail and animates the map camera to the hotel.
- Saving a new stay animates the map to the new pin.
- All displayed branding says "Hotelly" (removes "Hotel Logger" naming).

### Components

| Unit | Purpose |
|------|---------|
| `HotelStay` (model, v2) | A stay: hotel identity + location + date range + user annotations. |
| `BrandMatch` (model) | Named struct replacing the `(portfolio, brand, confidence)` tuple used throughout. |
| `HotelSearchService` | Existing MapKit search, updated to capture structured city/country. |
| `StatsCalculator` | Pure functions: timeline grouping and passport aggregations. Unit-tested. |
| `HomeMapView` | Root: map + pins + overlay buttons + presents the sheet. |
| `StaysTimelineView` | Sheet content: Upcoming section, then past stays grouped by year. Add button, swipe-to-delete. |
| `StayDetailView` | Detail + edit mode (dates, rating, notes), contact actions, delete. |
| `AddStayFlow` | Existing search UI + confirm sheet gaining check-in/check-out pickers. |
| `PassportView` | Full-screen sheet: lifetime stats, per-year chart, breakdowns. |
| `BrandAvatar` | Shared brand initials/color avatar view (collapses 4 copy-pasted helpers). |

## Data Model (HotelStay v2)

Fresh SwiftData store; no migration.

- Kept: `name`, `address`, `city`, `latitude`, `longitude`, `brandId`, `portfolioId`, `phoneNumber`, `websiteURL`, `createdAt`.
- `stayDate` → replaced by `checkInDate: Date` and `checkOutDate: Date`.
- New: `country: String`, `notes: String?`, `rating: Int?` (1–5).
- Computed: `nights` (calendar days between check-in and check-out, minimum 1), `isUpcoming` (`checkOutDate` is in the future), `coordinate`.
- `city` and `country` are captured from the map item's structured address data at add time, with a `CLGeocoder` reverse-geocode fallback — never parsed by splitting the display-address string.
- `HotellyApp` container setup: if the `ModelContainer` fails to create, fail loudly (`fatalError` with the underlying error). The silent store-delete-and-retry block is removed entirely.

## Feature Behavior

### Stays timeline (sheet)

- Sections: **Upcoming** (soonest check-in first), then past stays grouped by year, newest first.
- Row: `BrandAvatar`, hotel name, city, date range, nights badge.
- Prominent add button opens the search flow as a sheet above the timeline sheet.
- Swipe-to-delete with no confirmation (consistent with current behavior).
- Empty state invites the user to add their first stay.

### Add flow

- Search behavior unchanged (MapKit local search, debounced, brand matching).
- Confirm sheet gains check-in / check-out `DatePicker`s, defaulting to today → tomorrow. Check-out is constrained to be after check-in.
- On save: structured city/country captured, sheet dismisses, map animates to the new pin.

### Stay detail

- Pushed within the sheet's navigation stack (no modal-over-modal).
- Shows: brand card, date range + nights, rating, notes, contact actions (call / website / open in Maps), delete.
- Edit mode: dates, rating (1–5 stars), notes. Name/address/location are not editable this pass.
- The per-stay mini-map and Look Around preview are removed — the live map sits behind the sheet.

### Passport

- Full-screen sheet from the map overlay button.
- Lifetime counters: total nights, total stays, unique hotels, cities, countries, brands.
- Nights-per-year bar chart (Swift Charts).
- Breakdowns: top brands, top portfolios, top cities (by nights).
- Upcoming stays are excluded from passport aggregations (only completed nights count); the timeline still shows them.
- All aggregation logic lives in `StatsCalculator` (pure, unit-tested), not in views.

## Code Health (in scope)

- `NavigationView` → `NavigationStack` everywhere.
- `(portfolio, brand, confidence)` tuples → `BrandMatch` struct.
- Four `brandInitials` copies → one `BrandAvatar` component.
- Search errors (currently published but never rendered) get a visible error state in the search UI.
- "Hotel Logger" display strings → "Hotelly".

## Error Handling

- Container creation failure: crash loudly with the error (development posture; no data destruction).
- Search failure: inline error state with retry, instead of silently empty results.
- City/country unresolvable: store empty country rather than a guessed one; passport counts only non-empty countries.

## Testing

- Unit tests (new `StatsCalculator` + model): nights computation (incl. same-day and multi-week stays), upcoming/past classification, year grouping, passport aggregations (counts, per-year nights, top-N breakdowns, upcoming exclusion).
- Existing `BrandManager` matching behavior gets characterization tests since `BrandMatch` refactor touches it.
- UI test scaffolding unchanged.
