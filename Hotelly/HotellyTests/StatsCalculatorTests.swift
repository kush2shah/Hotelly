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

    @Test func passportNightsByYearFillsGapYearsWithZero() {
        let s2023 = makeStay(checkIn: date(2023, 5, 1), checkOut: date(2023, 5, 3))   // 2 nights
        let s2026 = makeStay(checkIn: date(2026, 2, 1), checkOut: date(2026, 2, 2))   // 1 night
        let stats = StatsCalculator.passport(for: [s2023, s2026], asOf: now)

        #expect(stats.nightsByYear == [
            YearNights(year: 2023, nights: 2),
            YearNights(year: 2024, nights: 0),
            YearNights(year: 2025, nights: 0),
            YearNights(year: 2026, nights: 1),
        ])
    }

    @Test func passportTopLimitTruncatesAndTiesBreakByKeyAscending() {
        let b = makeStay(brandId: "b-brand", checkIn: date(2026, 1, 1), checkOut: date(2026, 1, 3))  // 2 nights
        let a = makeStay(brandId: "a-brand", checkIn: date(2026, 2, 1), checkOut: date(2026, 2, 3))  // 2 nights (tie)
        let c = makeStay(brandId: "c-brand", checkIn: date(2026, 3, 1), checkOut: date(2026, 3, 4))  // 3 nights
        let d = makeStay(brandId: "d-brand", checkIn: date(2026, 4, 1), checkOut: date(2026, 4, 2))  // 1 night
        let stats = StatsCalculator.passport(for: [b, a, c, d], asOf: now, topLimit: 3)

        #expect(stats.topBrands == [
            CountedKey(key: "c-brand", nights: 3),
            CountedKey(key: "a-brand", nights: 2),   // nights tie broken by key ascending
            CountedKey(key: "b-brand", nights: 2),
        ])                                            // d-brand truncated by topLimit
    }

    @Test func passportTopPortfoliosAggregateNightsAcrossStays() {
        let m1 = makeStay(portfolioId: "marriott-bonvoy", checkIn: date(2026, 1, 1), checkOut: date(2026, 1, 3))  // 2 nights
        let m2 = makeStay(portfolioId: "marriott-bonvoy", checkIn: date(2026, 2, 1), checkOut: date(2026, 2, 2))  // 1 night
        let h = makeStay(portfolioId: "hilton-honors", checkIn: date(2026, 3, 1), checkOut: date(2026, 3, 3))     // 2 nights
        let stats = StatsCalculator.passport(for: [m1, m2, h], asOf: now)

        #expect(stats.topPortfolios == [
            CountedKey(key: "marriott-bonvoy", nights: 3),
            CountedKey(key: "hilton-honors", nights: 2),
        ])
    }

    @Test func uniqueHotelsDistinguishesSameNameAcrossCities() {
        let austinA = makeStay(name: "Moxy", city: "Austin, TX",
                               checkIn: date(2026, 1, 1), checkOut: date(2026, 1, 2))
        let denver = makeStay(name: "Moxy", city: "Denver, CO",
                              checkIn: date(2026, 2, 1), checkOut: date(2026, 2, 2))
        let austinB = makeStay(name: "Moxy", city: "Austin, TX",
                               checkIn: date(2026, 3, 1), checkOut: date(2026, 3, 2))
        let stats = StatsCalculator.passport(for: [austinA, denver, austinB], asOf: now)

        #expect(stats.uniqueHotels == 2)
    }
}
