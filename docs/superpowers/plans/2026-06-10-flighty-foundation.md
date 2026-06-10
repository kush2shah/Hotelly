# Hotelly Flighty-Foundation Pass Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Turn Hotelly into a map-first, Flighty-style stay tracker: HotelStay v2 data model (check-in/check-out, nights, country, notes, rating), full-screen map home with a persistent bottom-sheet timeline, passport-style stats screen, plus code-health fixes.

**Architecture:** Root view is a MapKit map with brand-colored pins for every stay; a non-dismissible `.sheet` with detents holds the stays timeline (its own `NavigationStack`, detail pushes inside it). All aggregation logic lives in a pure `StatsCalculator`. Brand matching keeps the existing `BrandManager` but returns a named `BrandMatch` struct instead of tuples. Fresh SwiftData store, no migration (approved in spec).

**Tech Stack:** SwiftUI, SwiftData, MapKit (iOS 26 `MKAddressRepresentations` API), Swift Charts, Swift Testing (`import Testing`, `@Test`, `#expect`).

**Spec:** `docs/superpowers/specs/2026-06-10-flighty-foundation-design.md`

---

## Environment Facts (read first)

- Repo root: `/Users/kush/Developer/Hotelly`. The Xcode project is at `Hotelly/Hotelly.xcodeproj` (one level down). All file paths below are relative to repo root.
- The project uses **Xcode synchronized file groups** (`PBXFileSystemSynchronizedRootGroup`): creating/deleting `.swift` files on disk automatically updates the project. **Never edit `project.pbxproj`.**
- Unit tests use **Swift Testing**, not XCTest. Test target is `HotellyTests`.
- Build command (≈1–3 min):
  `xcodebuild build -project Hotelly/Hotelly.xcodeproj -scheme Hotelly -destination 'platform=iOS Simulator,name=iPhone 17' 2>&1 | tail -5`
  Expected last line: `** BUILD SUCCEEDED **`
- Test command (≈2–5 min):
  `xcodebuild test -project Hotelly/Hotelly.xcodeproj -scheme Hotelly -destination 'platform=iOS Simulator,name=iPhone 17' -only-testing:HotellyTests 2>&1 | tail -5`
  Expected last line: `** TEST SUCCEEDED **`
- `BrandManager` is a `@MainActor` singleton that loads `brands.json` from the app bundle; unit tests are hosted in the app, so the bundle resource is available. Annotate tests that touch it with `@MainActor`.
- Real brand IDs usable in tests (from `brands.json`): brand `park-hyatt` (name "Park Hyatt") in portfolio `world-of-hyatt`; brand `conrad` (name "Conrad Hotels") in portfolio `hilton-honors`.
- iOS 26 structured address API (verified in SDK headers): `mapItem.addressRepresentations?.cityWithContext(.short)` returns e.g. `"Cupertino, CA"` (no country); `mapItem.addressRepresentations?.regionName` returns e.g. `"United States"`.
- SwiftData `@Model` classes conform to `Identifiable` and `Hashable` via `PersistentModel`; instances can be created standalone (no container) in unit tests.

---

### Task 1: HotelStay v2 model + demolition of the old home

Replaces `Item.swift` with a real `HotelStay` model (check-in/check-out, country, notes, rating), removes the three views being replaced this pass, removes the data-destroying container fallback, and leaves the app compiling with a temporary placeholder root.

**Files:**
- Create: `Hotelly/Hotelly/Models/HotelStay.swift`
- Create: `Hotelly/HotellyTests/HotelStayTests.swift`
- Delete: `Hotelly/Hotelly/Item.swift`, `Hotelly/Hotelly/ContentView.swift`, `Hotelly/Hotelly/Views/HotelStaysListView.swift`, `Hotelly/Hotelly/Views/CitiesListView.swift`
- Modify: `Hotelly/Hotelly/HotellyApp.swift` (whole file shown below)
- Modify: `Hotelly/Hotelly/Views/HotelSearchView.swift` (only `addHotelToLog()` and the `#Preview`)

- [ ] **Step 1: Write the failing tests**

Create `Hotelly/HotellyTests/HotelStayTests.swift`:

```swift
import Testing
import Foundation
@testable import Hotelly

struct HotelStayTests {

    private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        Calendar.current.date(from: DateComponents(year: year, month: month, day: day))!
    }

    private func makeStay(checkIn: Date, checkOut: Date) -> HotelStay {
        HotelStay(
            name: "Test Hotel",
            address: "1 Main St, Austin, TX",
            city: "Austin, TX",
            country: "United States",
            latitude: 30.27,
            longitude: -97.74,
            checkInDate: checkIn,
            checkOutDate: checkOut
        )
    }

    @Test func oneNightStay() {
        let stay = makeStay(checkIn: date(2026, 6, 1), checkOut: date(2026, 6, 2))
        #expect(stay.nights == 1)
    }

    @Test func twoWeekStay() {
        let stay = makeStay(checkIn: date(2026, 6, 1), checkOut: date(2026, 6, 15))
        #expect(stay.nights == 14)
    }

    @Test func sameDayStayCountsAsOneNight() {
        let stay = makeStay(checkIn: date(2026, 6, 1), checkOut: date(2026, 6, 1))
        #expect(stay.nights == 1)
    }

    @Test func stayWithFutureCheckOutIsUpcoming() {
        let stay = makeStay(checkIn: date(2026, 6, 18), checkOut: date(2026, 6, 22))
        #expect(stay.isUpcoming(asOf: date(2026, 6, 10)))
        #expect(stay.isUpcoming(asOf: date(2026, 6, 20)))   // mid-stay still shows as upcoming
        #expect(!stay.isUpcoming(asOf: date(2026, 6, 23)))
    }
}
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `xcodebuild test -project Hotelly/Hotelly.xcodeproj -scheme Hotelly -destination 'platform=iOS Simulator,name=iPhone 17' -only-testing:HotellyTests 2>&1 | tail -5`
Expected: `** TEST FAILED **` (compile error — `HotelStay` has no `country`/`checkInDate` parameters yet).

- [ ] **Step 3: Create the v2 model**

Create `Hotelly/Hotelly/Models/HotelStay.swift`:

```swift
import Foundation
import SwiftData
import CoreLocation

@Model
final class HotelStay {
    var name: String
    var address: String
    var city: String
    var country: String
    var latitude: Double
    var longitude: Double
    var brandId: String?
    var portfolioId: String?
    var phoneNumber: String?
    var websiteURL: String?
    var checkInDate: Date
    var checkOutDate: Date
    var notes: String?
    var rating: Int?
    var createdAt: Date

    init(
        name: String,
        address: String,
        city: String,
        country: String,
        latitude: Double,
        longitude: Double,
        brandId: String? = nil,
        portfolioId: String? = nil,
        phoneNumber: String? = nil,
        websiteURL: String? = nil,
        checkInDate: Date,
        checkOutDate: Date,
        notes: String? = nil,
        rating: Int? = nil
    ) {
        self.name = name
        self.address = address
        self.city = city
        self.country = country
        self.latitude = latitude
        self.longitude = longitude
        self.brandId = brandId
        self.portfolioId = portfolioId
        self.phoneNumber = phoneNumber
        self.websiteURL = websiteURL
        self.checkInDate = checkInDate
        self.checkOutDate = checkOutDate
        self.notes = notes
        self.rating = rating
        self.createdAt = Date()
    }

    /// Whole nights between check-in and check-out; a stay is always at least 1 night.
    var nights: Int {
        let calendar = Calendar.current
        let days = calendar.dateComponents(
            [.day],
            from: calendar.startOfDay(for: checkInDate),
            to: calendar.startOfDay(for: checkOutDate)
        ).day ?? 0
        return max(1, days)
    }

    /// A stay is upcoming (shown in the Upcoming timeline section, excluded
    /// from passport stats) until its check-out date has passed.
    func isUpcoming(asOf date: Date = Date()) -> Bool {
        checkOutDate > date
    }

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}
```

- [ ] **Step 4: Demolish replaced views and the old model file**

```bash
git rm Hotelly/Hotelly/Item.swift Hotelly/Hotelly/ContentView.swift Hotelly/Hotelly/Views/HotelStaysListView.swift Hotelly/Hotelly/Views/CitiesListView.swift
```

- [ ] **Step 5: Replace HotellyApp.swift (removes data-destroying fallback, placeholder root)**

Replace the entire contents of `Hotelly/Hotelly/HotellyApp.swift` with:

```swift
import SwiftUI
import SwiftData

@main
struct HotellyApp: App {
    var sharedModelContainer: ModelContainer = {
        do {
            return try ModelContainer(for: HotelStay.self)
        } catch {
            // Development posture per spec: fail loudly, never silently
            // delete the user's store.
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            // Temporary root — replaced by HomeMapView in Task 8.
            VStack(spacing: 12) {
                Image(systemName: "building.2.fill")
                    .font(.system(size: 60))
                    .foregroundColor(.accentColor)
                Text("Hotelly")
                    .font(.largeTitle)
                    .bold()
            }
        }
        .modelContainer(sharedModelContainer)
    }
}
```

Note: the old store on any dev device/simulator has an incompatible schema. If the app crashes at launch with a migration error during manual testing, delete the app from the simulator and reinstall — approved in the spec ("reset is fine").

- [ ] **Step 6: Fix the HotelStay constructor call in HotelSearchView**

In `Hotelly/Hotelly/Views/HotelSearchView.swift`, replace the `addHotelToLog()` method (it currently parses city from the address string and passes `stayDate`) with:

```swift
    private func addHotelToLog() {
        let checkIn = Calendar.current.startOfDay(for: Date())
        let checkOut = Calendar.current.date(byAdding: .day, value: 1, to: checkIn)!

        let hotelStay = HotelStay(
            name: result.name,
            address: result.address,
            city: "",     // structured city/country capture lands in Task 5
            country: "",
            latitude: result.coordinate.latitude,
            longitude: result.coordinate.longitude,
            brandId: result.brandMatch?.brand.id,
            portfolioId: result.brandMatch?.portfolio.id,
            phoneNumber: result.phoneNumber,
            websiteURL: result.url?.absoluteString,
            checkInDate: checkIn,
            checkOutDate: checkOut
        )

        modelContext.insert(hotelStay)
    }
```

- [ ] **Step 7: Run tests to verify they pass**

Run: `xcodebuild test -project Hotelly/Hotelly.xcodeproj -scheme Hotelly -destination 'platform=iOS Simulator,name=iPhone 17' -only-testing:HotellyTests 2>&1 | tail -5`
Expected: `** TEST SUCCEEDED **`

- [ ] **Step 8: Commit**

```bash
git add -A Hotelly
git commit -m "feat: HotelStay v2 model (date range, country, notes, rating); remove old home views and data-destroying container fallback"
```

---

### Task 2: BrandMatch struct replaces tuples; BrandManager cleanup

Replaces the anonymous `(portfolio, brand, confidence)` tuples with a `BrandMatch` struct, adds `findPortfolio(byId:)` (needed by Passport in Task 9), deletes the dead mock `Hotel` type and `getPortfolioStats`/`PortfolioStats`, and pins current matching behavior with characterization tests.

**Files:**
- Create: `Hotelly/Hotelly/Models/BrandMatch.swift`
- Create: `Hotelly/HotellyTests/BrandManagerTests.swift`
- Modify: `Hotelly/Hotelly/Models/BrandManager.swift`
- Modify: `Hotelly/Hotelly/Services/HotelSearchService.swift`
- Modify: `Hotelly/Hotelly/Views/HotelSearchView.swift`

- [ ] **Step 1: Write the failing tests**

Create `Hotelly/HotellyTests/BrandManagerTests.swift`:

```swift
import Testing
@testable import Hotelly

@MainActor
struct BrandManagerTests {

    @Test func matchesParkHyattByName() {
        let match = BrandManager.shared.matchBrand(hotelName: "Park Hyatt Tokyo")
        #expect(match?.brand.id == "park-hyatt")
        #expect(match?.portfolio.id == "world-of-hyatt")
        #expect((match?.confidence ?? 0) > 0.5)
    }

    @Test func returnsNilForUnknownName() {
        let match = BrandManager.shared.matchBrand(hotelName: "Zzyzx Roadside Lodging")
        #expect(match == nil)
    }

    @Test func findsBrandByIdWithFullConfidence() {
        let match = BrandManager.shared.findBrand(byId: "conrad")
        #expect(match?.brand.name == "Conrad Hotels")
        #expect(match?.portfolio.id == "hilton-honors")
        #expect(match?.confidence == 1.0)
    }

    @Test func findsPortfolioById() {
        #expect(BrandManager.shared.findPortfolio(byId: "world-of-hyatt")?.name == "World of Hyatt")
    }

    @Test func findBrandReturnsNilForUnknownId() {
        #expect(BrandManager.shared.findBrand(byId: "not-a-brand") == nil)
    }
}
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `xcodebuild test -project Hotelly/Hotelly.xcodeproj -scheme Hotelly -destination 'platform=iOS Simulator,name=iPhone 17' -only-testing:HotellyTests 2>&1 | tail -5`
Expected: `** TEST FAILED **` (compile error — `findBrand` returns a tuple without `confidence`; no `findPortfolio`).

- [ ] **Step 3: Create BrandMatch**

Create `Hotelly/Hotelly/Models/BrandMatch.swift`:

```swift
import Foundation

/// A resolved hotel brand: the brand, its loyalty portfolio, and how
/// confident the match is (1.0 for exact ID lookups).
struct BrandMatch {
    let portfolio: BrandPortfolio
    let brand: HotelBrand
    let confidence: Double
}
```

- [ ] **Step 4: Refactor BrandManager**

In `Hotelly/Hotelly/Models/BrandManager.swift`:

4a. Replace `findBrand(byId:)` with:

```swift
    /// Find a brand by exact ID match
    func findBrand(byId id: String) -> BrandMatch? {
        guard let database = database else { return nil }

        for portfolio in database.portfolios {
            if let brand = portfolio.brands.first(where: { $0.id == id }) {
                return BrandMatch(portfolio: portfolio, brand: brand, confidence: 1.0)
            }
        }
        return nil
    }

    /// Find a portfolio (loyalty program) by exact ID match
    func findPortfolio(byId id: String) -> BrandPortfolio? {
        database?.portfolios.first(where: { $0.id == id })
    }
```

4b. In `matchBrand(hotelName:)`, change the declared return type from
`(portfolio: BrandPortfolio, brand: HotelBrand, confidence: Double)?` to `BrandMatch?`, and replace the final return block:

```swift
        // Only return matches with >50% confidence
        if let match = bestMatch, match.2 > 0.5 {
            return BrandMatch(portfolio: match.0, brand: match.1, confidence: match.2)
        }

        return nil
```

(The internal `bestMatch` tuple can stay — it's local to the function.)

4c. Delete from the bottom of the file: the entire `getPortfolioStats(portfolio:userStays:)` method, the `PortfolioStats` struct, and the `// MARK: - Mock Hotel Type for Example` section with the `struct Hotel`. Keep `BrandError`.

- [ ] **Step 5: Update HotelSearchService and HotelSearchView to the new type**

In `Hotelly/Hotelly/Services/HotelSearchService.swift`:
- In `HotelSearchResult`, change `let brandMatch: (portfolio: BrandPortfolio, brand: HotelBrand, confidence: Double)?` to `let brandMatch: BrandMatch?`.
- Delete the now-unused `hasBrandMatch` computed property, the `matchConfidence` computed property, and the entire nested `MatchConfidence` enum (nothing renders them; YAGNI).

In `Hotelly/Hotelly/Views/HotelSearchView.swift`, change the signature of `HotelDetailSheet.brandSection` from
`private func brandSection(_ brandMatch: (portfolio: BrandPortfolio, brand: HotelBrand, confidence: Double)) -> some View`
to
`private func brandSection(_ brandMatch: BrandMatch) -> some View`.
All member accesses (`brandMatch.brand`, `.portfolio`, `.confidence`) keep working unchanged.

- [ ] **Step 6: Run tests to verify they pass**

Run: `xcodebuild test -project Hotelly/Hotelly.xcodeproj -scheme Hotelly -destination 'platform=iOS Simulator,name=iPhone 17' -only-testing:HotellyTests 2>&1 | tail -5`
Expected: `** TEST SUCCEEDED **`

- [ ] **Step 7: Commit**

```bash
git add -A Hotelly
git commit -m "refactor: BrandMatch struct replaces brand tuples; add findPortfolio; drop dead mock Hotel and PortfolioStats"
```

---

### Task 3: Shared BrandAvatar component

One avatar view (brand color + initials, or a generic building glyph) replacing the copy-pasted `brandInitials` helpers.

**Files:**
- Create: `Hotelly/Hotelly/Views/Components/BrandAvatar.swift`
- Create: `Hotelly/HotellyTests/BrandAvatarTests.swift`
- Modify: `Hotelly/Hotelly/Views/HotelSearchView.swift`

- [ ] **Step 1: Write the failing tests**

Create `Hotelly/HotellyTests/BrandAvatarTests.swift`:

```swift
import Testing
@testable import Hotelly

struct BrandAvatarTests {

    @Test func initialsForTwoWordName() {
        #expect(BrandAvatar.initials(for: "Park Hyatt") == "PH")
    }

    @Test func initialsForSingleWordName() {
        #expect(BrandAvatar.initials(for: "Sheraton") == "SH")
    }

    @Test func initialsForThreeWordNameUsesFirstTwoWords() {
        #expect(BrandAvatar.initials(for: "The Luxury Collection") == "TL")
    }
}
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `xcodebuild test -project Hotelly/Hotelly.xcodeproj -scheme Hotelly -destination 'platform=iOS Simulator,name=iPhone 17' -only-testing:HotellyTests 2>&1 | tail -5`
Expected: `** TEST FAILED **` (compile error — `BrandAvatar` doesn't exist).

- [ ] **Step 3: Create the component**

Create `Hotelly/Hotelly/Views/Components/BrandAvatar.swift`:

```swift
import SwiftUI

/// Square avatar for a hotel brand: brand color with initials, or a
/// generic building glyph when no brand is known.
struct BrandAvatar: View {
    let brand: HotelBrand?
    var size: CGFloat = 50

    var body: some View {
        ZStack {
            if let brand {
                brand.colorPalette.primaryColor()
                Text(Self.initials(for: brand.name))
                    .font(.system(size: size * 0.34, weight: .bold))
                    .foregroundColor(.white)
            } else {
                Color(.systemGray5)
                Image(systemName: "building.2")
                    .font(.system(size: size * 0.4))
                    .foregroundColor(.secondary)
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: size * 0.16))
    }

    static func initials(for name: String) -> String {
        let words = name.split(separator: " ")
        if words.count >= 2 {
            return String(words[0].prefix(1) + words[1].prefix(1)).uppercased()
        }
        return String(name.prefix(2)).uppercased()
    }
}

#Preview {
    HStack {
        BrandAvatar(brand: nil)
        BrandAvatar(brand: nil, size: 28)
    }
}
```

- [ ] **Step 4: Use it in HotelSearchView**

In `Hotelly/Hotelly/Views/HotelSearchView.swift`:

4a. In `HotelSearchResultRow`, replace the `brandLogo` computed property and its call site. The body's first child becomes:

```swift
            BrandAvatar(brand: result.brandMatch?.brand, size: 50)
```

(delete the old `brandLogo` property, the `.frame(width: 50, height: 50)`, `.background(Color(.systemGray5))`, and `.cornerRadius(8)` modifiers that decorated it, and the `brandInitials(_:)` helper in this struct).

4b. In `HotelDetailSheet.brandSection`, replace the placeholder `Circle().fill(...)` with:

```swift
                BrandAvatar(brand: brandMatch.brand, size: 60)
```

- [ ] **Step 5: Run tests to verify they pass**

Run: `xcodebuild test -project Hotelly/Hotelly.xcodeproj -scheme Hotelly -destination 'platform=iOS Simulator,name=iPhone 17' -only-testing:HotellyTests 2>&1 | tail -5`
Expected: `** TEST SUCCEEDED **`

- [ ] **Step 6: Commit**

```bash
git add -A Hotelly
git commit -m "feat: shared BrandAvatar component replaces copy-pasted brand initials helpers"
```

---

### Task 4: StatsCalculator (timeline grouping + passport aggregations)

Pure aggregation logic, fully unit-tested. Views in later tasks only render its output.

**Files:**
- Create: `Hotelly/Hotelly/Services/StatsCalculator.swift`
- Create: `Hotelly/HotellyTests/StatsCalculatorTests.swift`

- [ ] **Step 1: Write the failing tests**

Create `Hotelly/HotellyTests/StatsCalculatorTests.swift`:

```swift
import Testing
import Foundation
@testable import Hotelly

struct StatsCalculatorTests {

    private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        Calendar.current.date(from: DateComponents(year: year, month: month, day: day))!
    }

    private func makeStay(
        name: String = "Test Hotel",
        city: String = "Austin, TX",
        country: String = "United States",
        brandId: String? = nil,
        portfolioId: String? = nil,
        checkIn: Date,
        checkOut: Date
    ) -> HotelStay {
        HotelStay(
            name: name,
            address: "1 Main St",
            city: city,
            country: country,
            latitude: 30.27,
            longitude: -97.74,
            brandId: brandId,
            portfolioId: portfolioId,
            checkInDate: checkIn,
            checkOutDate: checkOut
        )
    }

    // Fixed "now" for all tests
    private var now: Date { date(2026, 6, 10) }

    @Test func timelineSplitsUpcomingFromPast() {
        let past = makeStay(checkIn: date(2026, 3, 9), checkOut: date(2026, 3, 12))
        let upcoming = makeStay(checkIn: date(2026, 6, 18), checkOut: date(2026, 6, 22))
        let sections = StatsCalculator.timeline(for: [past, upcoming], asOf: now)

        #expect(sections.upcoming == [upcoming])
        #expect(sections.pastByYear.count == 1)
        #expect(sections.pastByYear[0].year == 2026)
        #expect(sections.pastByYear[0].stays == [past])
    }

    @Test func timelineSortsUpcomingSoonestFirstAndPastNewestFirst() {
        let farFuture = makeStay(checkIn: date(2026, 9, 1), checkOut: date(2026, 9, 3))
        let nearFuture = makeStay(checkIn: date(2026, 6, 18), checkOut: date(2026, 6, 22))
        let older2025 = makeStay(checkIn: date(2025, 2, 1), checkOut: date(2025, 2, 3))
        let newer2025 = makeStay(checkIn: date(2025, 11, 1), checkOut: date(2025, 11, 3))
        let sections = StatsCalculator.timeline(
            for: [farFuture, older2025, nearFuture, newer2025], asOf: now)

        #expect(sections.upcoming == [nearFuture, farFuture])
        #expect(sections.pastByYear.map(\.year) == [2025])
        #expect(sections.pastByYear[0].stays == [newer2025, older2025])
    }

    @Test func timelineYearsAreNewestFirst() {
        let s2024 = makeStay(checkIn: date(2024, 5, 1), checkOut: date(2024, 5, 3))
        let s2025 = makeStay(checkIn: date(2025, 5, 1), checkOut: date(2025, 5, 3))
        let sections = StatsCalculator.timeline(for: [s2024, s2025], asOf: now)
        #expect(sections.pastByYear.map(\.year) == [2025, 2024])
    }

    @Test func passportCountsTotalsAndExcludesUpcoming() {
        let past1 = makeStay(name: "Conrad NYC", city: "New York, NY",
                             brandId: "conrad", portfolioId: "hilton-honors",
                             checkIn: date(2026, 5, 2), checkOut: date(2026, 5, 4))    // 2 nights
        let past2 = makeStay(name: "W Austin", city: "Austin, TX",
                             brandId: "w-hotels", portfolioId: "marriott-bonvoy",
                             checkIn: date(2026, 3, 9), checkOut: date(2026, 3, 12))   // 3 nights
        let upcoming = makeStay(name: "Park Hyatt Tokyo", city: "Tokyo", country: "Japan",
                                brandId: "park-hyatt", portfolioId: "world-of-hyatt",
                                checkIn: date(2026, 6, 18), checkOut: date(2026, 6, 22))
        let stats = StatsCalculator.passport(for: [past1, past2, upcoming], asOf: now)

        #expect(stats.totalStays == 2)
        #expect(stats.totalNights == 5)
        #expect(stats.uniqueHotels == 2)
        #expect(stats.uniqueCities == 2)
        #expect(stats.uniqueCountries == 1)   // upcoming Japan stay excluded
        #expect(stats.uniqueBrands == 2)
    }

    @Test func passportNightsByYearAscending() {
        let s2024 = makeStay(checkIn: date(2024, 5, 1), checkOut: date(2024, 5, 4))    // 3 nights
        let s2025a = makeStay(checkIn: date(2025, 5, 1), checkOut: date(2025, 5, 3))   // 2 nights
        let s2025b = makeStay(checkIn: date(2025, 8, 1), checkOut: date(2025, 8, 2))   // 1 night
        let stats = StatsCalculator.passport(for: [s2025a, s2024, s2025b], asOf: now)

        #expect(stats.nightsByYear == [
            YearNights(year: 2024, nights: 3),
            YearNights(year: 2025, nights: 2 + 1),
        ])
    }

    @Test func passportTopBrandsSortedByNightsDescending() {
        let conrad = makeStay(brandId: "conrad",
                              checkIn: date(2026, 1, 1), checkOut: date(2026, 1, 3))     // 2 nights
        let hyattA = makeStay(brandId: "park-hyatt",
                              checkIn: date(2026, 2, 1), checkOut: date(2026, 2, 4))     // 3 nights
        let hyattB = makeStay(brandId: "park-hyatt",
                              checkIn: date(2026, 3, 1), checkOut: date(2026, 3, 3))     // 2 nights
        let unbranded = makeStay(checkIn: date(2026, 4, 1), checkOut: date(2026, 4, 2))
        let stats = StatsCalculator.passport(for: [conrad, hyattA, hyattB, unbranded], asOf: now)

        #expect(stats.topBrands == [
            CountedKey(key: "park-hyatt", nights: 5),
            CountedKey(key: "conrad", nights: 2),
        ])
    }

    @Test func passportIgnoresEmptyCitiesAndCountries() {
        let blank = makeStay(city: "", country: "",
                             checkIn: date(2026, 1, 1), checkOut: date(2026, 1, 2))
        let stats = StatsCalculator.passport(for: [blank], asOf: now)
        #expect(stats.uniqueCities == 0)
        #expect(stats.uniqueCountries == 0)
        #expect(stats.topCities.isEmpty)
        #expect(stats.totalStays == 1)
    }
}
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `xcodebuild test -project Hotelly/Hotelly.xcodeproj -scheme Hotelly -destination 'platform=iOS Simulator,name=iPhone 17' -only-testing:HotellyTests 2>&1 | tail -5`
Expected: `** TEST FAILED **` (compile error — `StatsCalculator` doesn't exist).

- [ ] **Step 3: Implement StatsCalculator**

Create `Hotelly/Hotelly/Services/StatsCalculator.swift`:

```swift
import Foundation

/// Past stays for one calendar year, newest check-in first.
struct YearGroup: Equatable {
    let year: Int
    let stays: [HotelStay]
}

/// Timeline sections for the stays sheet.
struct TimelineSections: Equatable {
    let upcoming: [HotelStay]      // soonest check-in first
    let pastByYear: [YearGroup]    // newest year first
}

struct YearNights: Equatable {
    let year: Int
    let nights: Int
}

/// A grouping key (brand ID, portfolio ID, or city) with total nights.
struct CountedKey: Equatable {
    let key: String
    let nights: Int
}

/// Passport aggregations over completed stays only.
struct PassportStats: Equatable {
    let totalNights: Int
    let totalStays: Int
    let uniqueHotels: Int
    let uniqueCities: Int
    let uniqueCountries: Int
    let uniqueBrands: Int
    let nightsByYear: [YearNights]     // ascending year (chart x-axis)
    let topBrands: [CountedKey]        // key = brand ID
    let topPortfolios: [CountedKey]    // key = portfolio ID
    let topCities: [CountedKey]        // key = city
}

enum StatsCalculator {

    static func timeline(for stays: [HotelStay], asOf now: Date = Date()) -> TimelineSections {
        let upcoming = stays
            .filter { $0.isUpcoming(asOf: now) }
            .sorted { $0.checkInDate < $1.checkInDate }

        let past = stays.filter { !$0.isUpcoming(asOf: now) }
        let calendar = Calendar.current
        let pastByYear = Dictionary(grouping: past) { calendar.component(.year, from: $0.checkInDate) }
            .map { YearGroup(year: $0.key, stays: $0.value.sorted { $0.checkInDate > $1.checkInDate }) }
            .sorted { $0.year > $1.year }

        return TimelineSections(upcoming: upcoming, pastByYear: pastByYear)
    }

    static func passport(for stays: [HotelStay], asOf now: Date = Date(), topLimit: Int = 5) -> PassportStats {
        // Only completed stays count toward the passport.
        let completed = stays.filter { !$0.isUpcoming(asOf: now) }
        let calendar = Calendar.current

        let nightsByYear = Dictionary(grouping: completed) { calendar.component(.year, from: $0.checkInDate) }
            .map { YearNights(year: $0.key, nights: $0.value.reduce(0) { $0 + $1.nights }) }
            .sorted { $0.year < $1.year }

        return PassportStats(
            totalNights: completed.reduce(0) { $0 + $1.nights },
            totalStays: completed.count,
            uniqueHotels: Set(completed.map(\.name)).count,
            uniqueCities: Set(completed.map(\.city).filter { !$0.isEmpty }).count,
            uniqueCountries: Set(completed.map(\.country).filter { !$0.isEmpty }).count,
            uniqueBrands: Set(completed.compactMap(\.brandId)).count,
            nightsByYear: nightsByYear,
            topBrands: top(of: completed, by: \.brandId, limit: topLimit),
            topPortfolios: top(of: completed, by: \.portfolioId, limit: topLimit),
            topCities: top(of: completed, by: { $0.city.isEmpty ? nil : $0.city }, limit: topLimit)
        )
    }

    private static func top(
        of stays: [HotelStay],
        by key: (HotelStay) -> String?,
        limit: Int
    ) -> [CountedKey] {
        var nightsByKey: [String: Int] = [:]
        for stay in stays {
            guard let k = key(stay) else { continue }
            nightsByKey[k, default: 0] += stay.nights
        }
        return nightsByKey
            .map { CountedKey(key: $0.key, nights: $0.value) }
            .sorted { ($0.nights, $1.key) > ($1.nights, $0.key) }
            .prefix(limit)
            .map { $0 }
    }
}
```

Note on the sort: `($0.nights, $1.key) > ($1.nights, $0.key)` sorts by nights descending, then key ascending (the swapped keys invert the tiebreaker direction).

- [ ] **Step 4: Run tests to verify they pass**

Run: `xcodebuild test -project Hotelly/Hotelly.xcodeproj -scheme Hotelly -destination 'platform=iOS Simulator,name=iPhone 17' -only-testing:HotellyTests 2>&1 | tail -5`
Expected: `** TEST SUCCEEDED **`

- [ ] **Step 5: Commit**

```bash
git add -A Hotelly
git commit -m "feat: StatsCalculator for timeline grouping and passport aggregations"
```

---

### Task 5: Add-flow upgrade — structured city/country, stay dates, visible errors

The search result carries structured `city`/`country` from the iOS 26 address API; the confirm sheet gets check-in/check-out pickers; search errors become visible; `NavigationView` → `NavigationStack`.

**Files:**
- Modify: `Hotelly/Hotelly/Services/HotelSearchService.swift`
- Modify: `Hotelly/Hotelly/Views/HotelSearchView.swift`

No new unit tests: this task is MapKit/UI glue (MKMapItem and CLGeocoder aren't constructible/stubbable in a meaningful way without wrapping them, which isn't warranted yet). Verification is build + manual smoke test at the end of the plan.

- [ ] **Step 1: Add structured city/country to HotelSearchResult**

In `Hotelly/Hotelly/Services/HotelSearchService.swift`:

1a. In the `HotelSearchResult` struct, add two fields after `address`:

```swift
    let city: String
    let country: String
```

1b. In `searchHotels`, replace the `return HotelSearchResult(...)` call inside the `compactMap` with:

```swift
                    let representations = mapItem.addressRepresentations
                    return HotelSearchResult(
                        mapItem: mapItem,
                        name: name,
                        address: formatAddress(from: mapItem),
                        city: representations?.cityWithContext(.short) ?? "",
                        country: representations?.regionName ?? "",
                        coordinate: mapItem.location.coordinate,
                        phoneNumber: mapItem.phoneNumber,
                        url: mapItem.url,
                        brandMatch: brandMatch
                    )
```

(`cityWithContext(.short)` yields `"Cupertino, CA"`-style strings without the country; `regionName` yields `"United States"`. Both verified against the iOS 26 SDK headers.)

- [ ] **Step 2: Rewrite HotelDetailSheet with date pickers and async save**

In `Hotelly/Hotelly/Views/HotelSearchView.swift`, replace the entire `HotelDetailSheet` struct with:

```swift
struct HotelDetailSheet: View {
    let result: HotelSearchResult
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @State private var checkInDate = Calendar.current.startOfDay(for: Date())
    @State private var checkOutDate = Calendar.current.date(
        byAdding: .day, value: 1, to: Calendar.current.startOfDay(for: Date()))!
    @State private var isSaving = false

    private var nights: Int {
        let calendar = Calendar.current
        let days = calendar.dateComponents(
            [.day],
            from: calendar.startOfDay(for: checkInDate),
            to: calendar.startOfDay(for: checkOutDate)
        ).day ?? 0
        return max(1, days)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    if let brandMatch = result.brandMatch {
                        brandSection(brandMatch)
                    }
                    detailsSection
                    datesSection
                    actionButtons
                }
                .padding()
            }
            .navigationTitle("Hotel Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
        }
    }

    private func brandSection(_ brandMatch: BrandMatch) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Brand")
                .font(.caption)
                .foregroundColor(.secondary)

            HStack {
                BrandAvatar(brand: brandMatch.brand, size: 60)

                VStack(alignment: .leading) {
                    Text(brandMatch.brand.name)
                        .font(.title3)
                        .bold()

                    Text(brandMatch.portfolio.name)
                        .font(.subheadline)
                        .foregroundColor(.secondary)

                    Text(brandMatch.brand.tier.displayName)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }

    private var detailsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Details")
                .font(.caption)
                .foregroundColor(.secondary)

            VStack(alignment: .leading, spacing: 8) {
                Label(result.name, systemImage: "building.2")
                Label(result.address, systemImage: "mappin.and.ellipse")

                if let phone = result.phoneNumber {
                    Label(phone, systemImage: "phone")
                }

                if let url = result.url {
                    Label(url.absoluteString, systemImage: "link")
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
            }
        }
    }

    private var datesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Stay Dates")
                .font(.caption)
                .foregroundColor(.secondary)

            DatePicker("Check-in", selection: $checkInDate, displayedComponents: .date)
            DatePicker(
                "Check-out",
                selection: $checkOutDate,
                in: Calendar.current.date(byAdding: .day, value: 1, to: checkInDate)!...,
                displayedComponents: .date
            )

            Text("\(nights) night\(nights == 1 ? "" : "s")")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
        .onChange(of: checkInDate) { _, newValue in
            if checkOutDate <= newValue {
                checkOutDate = Calendar.current.date(byAdding: .day, value: 1, to: newValue)!
            }
        }
    }

    private var actionButtons: some View {
        VStack(spacing: 12) {
            Button {
                isSaving = true
                Task {
                    await addHotelToLog()
                    dismiss()
                }
            } label: {
                Group {
                    if isSaving {
                        ProgressView()
                            .tint(.white)
                    } else {
                        Text("Add to My Hotels")
                    }
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.accentColor)
                .foregroundColor(.white)
                .cornerRadius(10)
            }
            .disabled(isSaving)

            Button {
                result.mapItem.openInMaps()
            } label: {
                Text("Open in Maps")
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color(.systemGray5))
                    .foregroundColor(.primary)
                    .cornerRadius(10)
            }
        }
    }

    private func addHotelToLog() async {
        var city = result.city
        var country = result.country

        // Fallback when MapKit didn't supply structured address parts.
        if city.isEmpty || country.isEmpty {
            let location = CLLocation(
                latitude: result.coordinate.latitude,
                longitude: result.coordinate.longitude)
            if let placemark = try? await CLGeocoder().reverseGeocodeLocation(location).first {
                if city.isEmpty {
                    city = [placemark.locality, placemark.administrativeArea]
                        .compactMap { $0 }
                        .joined(separator: ", ")
                }
                if country.isEmpty {
                    country = placemark.country ?? ""
                }
            }
        }

        let hotelStay = HotelStay(
            name: result.name,
            address: result.address,
            city: city,
            country: country,
            latitude: result.coordinate.latitude,
            longitude: result.coordinate.longitude,
            brandId: result.brandMatch?.brand.id,
            portfolioId: result.brandMatch?.portfolio.id,
            phoneNumber: result.phoneNumber,
            websiteURL: result.url?.absoluteString,
            checkInDate: checkInDate,
            checkOutDate: checkOutDate
        )

        modelContext.insert(hotelStay)
    }
}
```

Also add `import CoreLocation` to the imports at the top of `HotelSearchView.swift` (CLGeocoder/CLLocation).

- [ ] **Step 3: Surface search errors and switch HotelSearchView to NavigationStack**

In `HotelSearchView` (the outer struct in the same file):

3a. Change `NavigationView {` to `NavigationStack {` in `body`.

3b. Replace the results `if/else` chain in `body` with:

```swift
                if searchService.isSearching {
                    ProgressView("Searching...")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if let error = searchService.error {
                    errorState(error)
                } else if searchService.searchResults.isEmpty && !searchQuery.isEmpty {
                    emptyState
                } else {
                    resultsList
                }
```

3c. Add the error state view alongside `emptyState`:

```swift
    private func errorState(_ error: Error) -> some View {
        VStack(spacing: 16) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 60))
                .foregroundColor(.secondary)

            Text("Search failed")
                .font(.headline)

            Text(error.localizedDescription)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)

            Button("Try Again") {
                Task {
                    await searchService.searchHotels(query: searchQuery)
                }
            }
            .buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }
```

- [ ] **Step 4: Build and run existing tests**

Run: `xcodebuild test -project Hotelly/Hotelly.xcodeproj -scheme Hotelly -destination 'platform=iOS Simulator,name=iPhone 17' -only-testing:HotellyTests 2>&1 | tail -5`
Expected: `** TEST SUCCEEDED **`

- [ ] **Step 5: Commit**

```bash
git add -A Hotelly
git commit -m "feat: structured city/country capture, stay date pickers, visible search errors"
```

---

### Task 6: StayDetailView (view + edit mode)

Detail screen pushed inside the timeline's navigation stack. Editable dates, rating, and notes; contact actions; delete. No mini-map (the live map sits behind the sheet).

**Files:**
- Create: `Hotelly/Hotelly/Views/StayDetailView.swift`

This view isn't referenced by anything until Task 7 — it just needs to compile.

- [ ] **Step 1: Create the view**

Create `Hotelly/Hotelly/Views/StayDetailView.swift`:

```swift
import SwiftUI
import SwiftData
import MapKit

/// Detail + edit screen for a logged stay. Pushed inside the timeline
/// sheet's NavigationStack.
struct StayDetailView: View {
    @Bindable var stay: HotelStay
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @State private var isEditing = false

    private var brandMatch: BrandMatch? {
        guard let brandId = stay.brandId else { return nil }
        return BrandManager.shared.findBrand(byId: brandId)
    }

    var body: some View {
        List {
            Section {
                HStack(spacing: 12) {
                    BrandAvatar(brand: brandMatch?.brand, size: 50)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(stay.name)
                            .font(.headline)

                        if let brandMatch {
                            Text("\(brandMatch.brand.name) · \(brandMatch.portfolio.name)")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }

                        Text(stay.address)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }

            Section("Stay") {
                if isEditing {
                    DatePicker("Check-in", selection: $stay.checkInDate, displayedComponents: .date)
                    DatePicker(
                        "Check-out",
                        selection: $stay.checkOutDate,
                        in: Calendar.current.date(byAdding: .day, value: 1, to: stay.checkInDate)!...,
                        displayedComponents: .date
                    )
                } else {
                    LabeledContent("Check-in") {
                        Text(stay.checkInDate, style: .date)
                    }
                    LabeledContent("Check-out") {
                        Text(stay.checkOutDate, style: .date)
                    }
                }
                LabeledContent("Nights", value: "\(stay.nights)")
            }

            Section("Rating") {
                ratingStars
            }

            Section("Notes") {
                if isEditing {
                    TextField("Notes", text: notesBinding, axis: .vertical)
                        .lineLimit(3...8)
                } else if let notes = stay.notes, !notes.isEmpty {
                    Text(notes)
                } else {
                    Text("No notes")
                        .foregroundColor(.secondary)
                }
            }

            Section {
                Button {
                    openInMaps()
                } label: {
                    Label("Open in Maps", systemImage: "map")
                }

                if let phone = stay.phoneNumber {
                    Button {
                        callHotel(phone)
                    } label: {
                        Label("Call Hotel", systemImage: "phone")
                    }
                }

                if let website = stay.websiteURL, let url = URL(string: website) {
                    Link(destination: url) {
                        Label("Visit Website", systemImage: "safari")
                    }
                }
            }

            Section {
                Button(role: .destructive) {
                    deleteStay()
                } label: {
                    Label("Delete Stay", systemImage: "trash")
                }
            }
        }
        .navigationTitle(stay.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(isEditing ? "Done" : "Edit") {
                    isEditing.toggle()
                }
            }
        }
        .onChange(of: stay.checkInDate) { _, newValue in
            if stay.checkOutDate <= newValue {
                stay.checkOutDate = Calendar.current.date(byAdding: .day, value: 1, to: newValue)!
            }
        }
    }

    private var notesBinding: Binding<String> {
        Binding(
            get: { stay.notes ?? "" },
            set: { stay.notes = $0.isEmpty ? nil : $0 }
        )
    }

    private var ratingStars: some View {
        HStack(spacing: 8) {
            ForEach(1...5, id: \.self) { star in
                Image(systemName: star <= (stay.rating ?? 0) ? "star.fill" : "star")
                    .foregroundColor(star <= (stay.rating ?? 0) ? .yellow : .secondary)
                    .onTapGesture {
                        guard isEditing else { return }
                        // Tapping the current rating clears it.
                        stay.rating = (stay.rating == star) ? nil : star
                    }
            }

            if isEditing {
                Spacer()
                Text("Tap to rate")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
    }

    private func deleteStay() {
        // Pop before deleting so the view never renders a deleted model.
        dismiss()
        modelContext.delete(stay)
    }

    private func openInMaps() {
        let mapItem = MKMapItem(location: CLLocation(latitude: stay.latitude, longitude: stay.longitude), address: nil)
        mapItem.name = stay.name
        mapItem.openInMaps()
    }

    private func callHotel(_ phone: String) {
        let cleaned = phone.replacingOccurrences(of: "[^0-9+]", with: "", options: .regularExpression)
        if let url = URL(string: "tel://\(cleaned)") {
            UIApplication.shared.open(url)
        }
    }
}
```

Note: `MKMapItem(location:address:)` is the iOS 26 initializer (the `MKPlacemark` one is deprecated there). If the build flags it, check the exact signature with Xcode autocomplete — the deprecated `MKMapItem(placemark:)` still compiles as a fallback.

- [ ] **Step 2: Build**

Run: `xcodebuild build -project Hotelly/Hotelly.xcodeproj -scheme Hotelly -destination 'platform=iOS Simulator,name=iPhone 17' 2>&1 | tail -5`
Expected: `** BUILD SUCCEEDED **`

- [ ] **Step 3: Commit**

```bash
git add -A Hotelly
git commit -m "feat: StayDetailView with edit mode for dates, rating, and notes"
```

---

### Task 7: StaysTimelineView (the bottom-sheet content)

Timeline list grouped by Upcoming / year via `StatsCalculator`, with add button, swipe-to-delete, and the sheet attachment points for search/passport/settings (nested sheets must be presented from inside the persistent sheet's content — presenting a second modal from the root view while the persistent sheet is up does not work).

**Files:**
- Create: `Hotelly/Hotelly/Views/StaysTimelineView.swift`

- [ ] **Step 1: Create the view**

Create `Hotelly/Hotelly/Views/StaysTimelineView.swift`:

```swift
import SwiftUI
import SwiftData

/// Content of the persistent bottom sheet: the stays timeline.
/// Owns the inner NavigationStack; stay detail pushes inside it.
/// Passport/settings sheets are attached HERE (not on HomeMapView)
/// because a second modal can only be presented from within the
/// already-presented persistent sheet.
struct StaysTimelineView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \HotelStay.checkInDate, order: .reverse) private var stays: [HotelStay]
    @Binding var selectedStay: HotelStay?
    @Binding var showPassport: Bool
    @Binding var showSettings: Bool
    @State private var showSearch = false

    private var sections: TimelineSections {
        StatsCalculator.timeline(for: stays)
    }

    var body: some View {
        NavigationStack {
            Group {
                if stays.isEmpty {
                    emptyState
                } else {
                    timelineList
                }
            }
            .navigationTitle("Stays")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showSearch = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                    }
                }
            }
            .navigationDestination(item: $selectedStay) { stay in
                StayDetailView(stay: stay)
            }
        }
        .sheet(isPresented: $showSearch) {
            HotelSearchView()
        }
        .sheet(isPresented: $showPassport) {
            // Replaced with PassportView in Task 9.
            Text("Passport")
        }
        .sheet(isPresented: $showSettings) {
            // Replaced with SettingsView in Task 10.
            Text("Settings")
        }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "building.2")
                .font(.system(size: 48))
                .foregroundColor(.secondary)

            Text("No stays yet")
                .font(.headline)

            Text("Add your first hotel stay to start building your travel history")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)

            Button {
                showSearch = true
            } label: {
                Label("Find & Add Hotel", systemImage: "magnifyingglass")
            }
            .buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var timelineList: some View {
        List {
            if !sections.upcoming.isEmpty {
                Section("Upcoming") {
                    staysSection(sections.upcoming)
                }
            }

            ForEach(sections.pastByYear, id: \.year) { group in
                Section(String(group.year)) {
                    staysSection(group.stays)
                }
            }
        }
        .listStyle(.insetGrouped)
    }

    private func staysSection(_ stays: [HotelStay]) -> some View {
        ForEach(stays) { stay in
            Button {
                selectedStay = stay
            } label: {
                StayRow(stay: stay)
            }
            .buttonStyle(.plain)
        }
        .onDelete { offsets in
            for index in offsets {
                modelContext.delete(stays[index])
            }
        }
    }
}

// MARK: - Stay Row

struct StayRow: View {
    let stay: HotelStay

    private var dateRangeText: String {
        let style = Date.FormatStyle.dateTime.month(.abbreviated).day()
        return "\(stay.checkInDate.formatted(style)) – \(stay.checkOutDate.formatted(style))"
    }

    var body: some View {
        HStack(spacing: 12) {
            BrandAvatar(
                brand: stay.brandId.flatMap { BrandManager.shared.findBrand(byId: $0)?.brand },
                size: 44
            )

            VStack(alignment: .leading, spacing: 2) {
                Text(stay.name)
                    .font(.headline)
                    .lineLimit(1)

                Text(stay.city.isEmpty ? stay.country : stay.city)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .lineLimit(1)

                Text(dateRangeText)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            Text("\(stay.nights) night\(stay.nights == 1 ? "" : "s")")
                .font(.caption)
                .bold()
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color.accentColor.opacity(0.15))
                .foregroundColor(.accentColor)
                .clipShape(Capsule())
        }
        .padding(.vertical, 2)
    }
}
```

- [ ] **Step 2: Build**

Run: `xcodebuild build -project Hotelly/Hotelly.xcodeproj -scheme Hotelly -destination 'platform=iOS Simulator,name=iPhone 17' 2>&1 | tail -5`
Expected: `** BUILD SUCCEEDED **`

- [ ] **Step 3: Commit**

```bash
git add -A Hotelly
git commit -m "feat: StaysTimelineView with upcoming/year sections and nights badges"
```

---

### Task 8: HomeMapView — map-first root with persistent sheet

The Flighty moment: full-screen map with brand-colored pins, persistent timeline sheet, Passport/Settings overlay buttons, camera animation on selection and on new stays. Wires into `HotellyApp` as the root.

**Files:**
- Create: `Hotelly/Hotelly/Views/HomeMapView.swift`
- Modify: `Hotelly/Hotelly/HotellyApp.swift` (root view only)

- [ ] **Step 1: Create the view**

Create `Hotelly/Hotelly/Views/HomeMapView.swift`:

```swift
import SwiftUI
import SwiftData
import MapKit

/// Root screen: full-screen map of every stay, with the timeline in a
/// persistent bottom sheet (Flighty-style).
struct HomeMapView: View {
    @Query private var stays: [HotelStay]
    @State private var selectedStay: HotelStay?
    @State private var showPassport = false
    @State private var showSettings = false
    @State private var cameraPosition: MapCameraPosition = .automatic
    @State private var sheetDetent: PresentationDetent = .medium

    var body: some View {
        Map(position: $cameraPosition) {
            ForEach(stays) { stay in
                Annotation(stay.name, coordinate: stay.coordinate) {
                    Button {
                        selectedStay = stay
                    } label: {
                        StayPin(stay: stay)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .mapStyle(.standard(elevation: .realistic))
        .overlay(alignment: .topTrailing) {
            VStack(spacing: 12) {
                mapButton(icon: "person.text.rectangle") {
                    showPassport = true
                }
                mapButton(icon: "gearshape") {
                    showSettings = true
                }
            }
            .padding(.trailing)
        }
        .sheet(isPresented: .constant(true)) {
            StaysTimelineView(
                selectedStay: $selectedStay,
                showPassport: $showPassport,
                showSettings: $showSettings
            )
            .presentationDetents([.height(96), .medium, .large], selection: $sheetDetent)
            .presentationBackgroundInteraction(.enabled(upThrough: .medium))
            .interactiveDismissDisabled()
        }
        .onChange(of: selectedStay) { _, stay in
            guard let stay else { return }
            flyTo(stay.coordinate)
        }
        .onChange(of: stays.count) { oldCount, newCount in
            guard newCount > oldCount,
                  let newest = stays.max(by: { $0.createdAt < $1.createdAt }) else { return }
            flyTo(newest.coordinate)
        }
    }

    private func flyTo(_ coordinate: CLLocationCoordinate2D) {
        withAnimation(.easeInOut(duration: 0.8)) {
            cameraPosition = .region(MKCoordinateRegion(
                center: coordinate,
                span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)
            ))
        }
    }

    private func mapButton(icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.title3)
                .frame(width: 44, height: 44)
                .background(.thinMaterial, in: Circle())
        }
    }
}

// MARK: - Map Pin

struct StayPin: View {
    let stay: HotelStay

    private var brandColor: Color {
        stay.brandId
            .flatMap { BrandManager.shared.findBrand(byId: $0)?.brand.colorPalette.primaryColor() }
            ?? Color.accentColor
    }

    var body: some View {
        ZStack {
            Circle()
                .fill(brandColor)
            Image(systemName: "bed.double.fill")
                .font(.system(size: 11))
                .foregroundColor(.white)
        }
        .frame(width: 28, height: 28)
        .overlay(Circle().stroke(.white, lineWidth: 2))
        .shadow(radius: 2)
    }
}

#Preview {
    HomeMapView()
        .modelContainer(for: HotelStay.self, inMemory: true)
}
```

- [ ] **Step 2: Make it the app root**

In `Hotelly/Hotelly/HotellyApp.swift`, replace the placeholder `WindowGroup` content (the `VStack` from Task 1) with:

```swift
        WindowGroup {
            HomeMapView()
        }
```

(keep `.modelContainer(sharedModelContainer)` on the `WindowGroup`).

- [ ] **Step 3: Build and run unit tests**

Run: `xcodebuild test -project Hotelly/Hotelly.xcodeproj -scheme Hotelly -destination 'platform=iOS Simulator,name=iPhone 17' -only-testing:HotellyTests 2>&1 | tail -5`
Expected: `** TEST SUCCEEDED **`

- [ ] **Step 4: Smoke-test in the simulator**

Boot the iPhone 17 simulator, install and launch, and verify: map appears with the timeline sheet at medium height; the sheet drags between detents but cannot be dismissed; the add flow (sheet → search "Hyatt" → pick result → dates → Add) creates a stay, the sheet returns, the map flies to the new pin and shows a colored pin; tapping the pin pushes the detail.

```bash
xcrun simctl boot "iPhone 17" 2>/dev/null
xcodebuild build -project Hotelly/Hotelly.xcodeproj -scheme Hotelly -destination 'platform=iOS Simulator,name=iPhone 17' 2>&1 | tail -2
PRODUCTS=$(xcodebuild -project Hotelly/Hotelly.xcodeproj -scheme Hotelly -destination 'platform=iOS Simulator,name=iPhone 17' -showBuildSettings 2>/dev/null | awk -F' = ' '/ BUILT_PRODUCTS_DIR/{print $2; exit}')
xcrun simctl install "iPhone 17" "$PRODUCTS/Hotelly.app"
xcrun simctl launch "iPhone 17" "$(defaults read "$PRODUCTS/Hotelly.app/Info" CFBundleIdentifier)"
```

If the app crashes at launch with a SwiftData migration error (old store from the pre-pass schema), uninstall first: `xcrun simctl uninstall "iPhone 17" <bundle-id>` and relaunch.

- [ ] **Step 5: Commit**

```bash
git add -A Hotelly
git commit -m "feat: map-first HomeMapView root with persistent timeline sheet and brand pins"
```

---

### Task 9: PassportView (stats + chart)

**Files:**
- Create: `Hotelly/Hotelly/Views/PassportView.swift`
- Modify: `Hotelly/Hotelly/Views/StaysTimelineView.swift` (swap placeholder)

- [ ] **Step 1: Create the view**

Create `Hotelly/Hotelly/Views/PassportView.swift`:

```swift
import SwiftUI
import SwiftData
import Charts

/// Passport: lifetime travel stats over completed stays.
struct PassportView: View {
    @Environment(\.dismiss) private var dismiss
    @Query private var stays: [HotelStay]

    private var stats: PassportStats {
        StatsCalculator.passport(for: stays)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    countersGrid

                    if !stats.nightsByYear.isEmpty {
                        nightsChart
                    }

                    if !stats.topBrands.isEmpty {
                        breakdown("Top Brands", items: stats.topBrands, label: brandName)
                    }

                    if !stats.topPortfolios.isEmpty {
                        breakdown("Top Programs", items: stats.topPortfolios, label: portfolioName)
                    }

                    if !stats.topCities.isEmpty {
                        breakdown("Top Cities", items: stats.topCities) { $0 }
                    }
                }
                .padding()
            }
            .navigationTitle("Passport")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }

    private var countersGrid: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 12) {
            counter("Nights", stats.totalNights)
            counter("Stays", stats.totalStays)
            counter("Hotels", stats.uniqueHotels)
            counter("Cities", stats.uniqueCities)
            counter("Countries", stats.uniqueCountries)
            counter("Brands", stats.uniqueBrands)
        }
    }

    private func counter(_ label: String, _ value: Int) -> some View {
        VStack(spacing: 4) {
            Text("\(value)")
                .font(.title)
                .bold()
            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }

    private var nightsChart: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Nights per Year")
                .font(.headline)

            Chart(stats.nightsByYear, id: \.year) { item in
                BarMark(
                    x: .value("Year", String(item.year)),
                    y: .value("Nights", item.nights)
                )
                .foregroundStyle(Color.accentColor)
                .cornerRadius(4)
            }
            .frame(height: 180)
        }
    }

    private func breakdown(
        _ title: String,
        items: [CountedKey],
        label: (String) -> String
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.headline)

            ForEach(items, id: \.key) { item in
                HStack {
                    Text(label(item.key))
                    Spacer()
                    Text("\(item.nights) night\(item.nights == 1 ? "" : "s")")
                        .foregroundColor(.secondary)
                }
                .font(.subheadline)
                .padding(.vertical, 4)
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }

    private func brandName(for id: String) -> String {
        BrandManager.shared.findBrand(byId: id)?.brand.name ?? id
    }

    private func portfolioName(for id: String) -> String {
        BrandManager.shared.findPortfolio(byId: id)?.name ?? id
    }
}

#Preview {
    PassportView()
        .modelContainer(for: HotelStay.self, inMemory: true)
}
```

- [ ] **Step 2: Swap the placeholder in StaysTimelineView**

In `Hotelly/Hotelly/Views/StaysTimelineView.swift`, replace:

```swift
        .sheet(isPresented: $showPassport) {
            // Replaced with PassportView in Task 9.
            Text("Passport")
        }
```

with:

```swift
        .sheet(isPresented: $showPassport) {
            PassportView()
        }
```

- [ ] **Step 3: Build and run unit tests**

Run: `xcodebuild test -project Hotelly/Hotelly.xcodeproj -scheme Hotelly -destination 'platform=iOS Simulator,name=iPhone 17' -only-testing:HotellyTests 2>&1 | tail -5`
Expected: `** TEST SUCCEEDED **`

- [ ] **Step 4: Commit**

```bash
git add -A Hotelly
git commit -m "feat: PassportView with lifetime counters, nights-per-year chart, and breakdowns"
```

---

### Task 10: Settings stub, naming sweep, final verification

**Files:**
- Create: `Hotelly/Hotelly/Views/SettingsView.swift`
- Modify: `Hotelly/Hotelly/Views/StaysTimelineView.swift` (swap placeholder)
- Modify: `README.md`

- [ ] **Step 1: Create the settings stub**

Create `Hotelly/Hotelly/Views/SettingsView.swift`:

```swift
import SwiftUI

/// Settings stub — real settings land in a later pass.
struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("About") {
                    LabeledContent("App", value: "Hotelly")
                    LabeledContent(
                        "Version",
                        value: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "—"
                    )
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
}
```

In `Hotelly/Hotelly/Views/StaysTimelineView.swift`, replace:

```swift
        .sheet(isPresented: $showSettings) {
            // Replaced with SettingsView in Task 10.
            Text("Settings")
        }
```

with:

```swift
        .sheet(isPresented: $showSettings) {
            SettingsView()
        }
```

- [ ] **Step 2: Naming and leftovers sweep**

Run:

```bash
grep -rn "Hotel Logger\|NavigationView\|stayDate" Hotelly/Hotelly --include="*.swift"
```

Expected: no output. If anything appears, fix it ("Hotel Logger" → "Hotelly"; `NavigationView` → `NavigationStack`; `stayDate` should not exist anywhere).

Update `README.md` to:

```markdown
# Hotelly

Track the hotels you've stayed at — a map of every stay, a timeline of trips, and a passport of your nights, cities, countries, and brands.
```

- [ ] **Step 3: Full verification**

Run the complete unit test suite:

`xcodebuild test -project Hotelly/Hotelly.xcodeproj -scheme Hotelly -destination 'platform=iOS Simulator,name=iPhone 17' -only-testing:HotellyTests 2>&1 | tail -5`
Expected: `** TEST SUCCEEDED **`

Then a final simulator smoke test (same as Task 8 Step 4) covering: add a stay with custom dates → pin appears + camera flies; edit the stay's rating and notes in detail; open Passport and confirm counters/chart reflect the data; open Settings; delete the stay via swipe.

- [ ] **Step 4: Commit**

```bash
git add -A
git commit -m "feat: settings stub, Hotelly naming sweep, README refresh"
```
