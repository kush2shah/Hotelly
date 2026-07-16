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

        // Zero-fill years with no stays: a categorical chart axis would
        // otherwise place 2020 next to 2026 and misrepresent travel cadence.
        let nightsTotals = Dictionary(grouping: completed) { calendar.component(.year, from: $0.checkInDate) }
            .mapValues { $0.reduce(0) { $0 + $1.nights } }
        let nightsByYear: [YearNights]
        if let minYear = nightsTotals.keys.min(), let maxYear = nightsTotals.keys.max() {
            nightsByYear = (minYear...maxYear).map { YearNights(year: $0, nights: nightsTotals[$0] ?? 0) }
        } else {
            nightsByYear = []
        }

        return PassportStats(
            totalNights: completed.reduce(0) { $0 + $1.nights },
            totalStays: completed.count,
            // Name+city pair: chain properties share terse POI names ("Moxy")
            // across cities and must not collapse into one hotel.
            uniqueHotels: Set(completed.map { "\($0.name)|\($0.city)" }).count,
            uniqueCities: Set(completed.map(\.city).filter { !$0.isEmpty }).count,
            uniqueCountries: Set(completed.map(\.country).filter { !$0.isEmpty }).count,
            uniqueBrands: Set(completed.compactMap(\.brandId)).count,
            nightsByYear: nightsByYear,
            topBrands: top(of: completed, by: { $0.brandId }, limit: topLimit),
            topPortfolios: top(of: completed, by: { $0.portfolioId }, limit: topLimit),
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
            // nights descending, then key ascending (swapped keys invert the tiebreaker)
            .sorted { ($0.nights, $1.key) > ($1.nights, $0.key) }
            .prefix(limit)
            .map { $0 }
    }
}
