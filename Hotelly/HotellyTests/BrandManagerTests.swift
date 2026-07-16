//
//  BrandManagerTests.swift
//  HotellyTests
//

import Testing
@testable import Hotelly

@MainActor
struct BrandManagerTests {

    /// Names the failure directly if brands.json ever stops loading from the
    /// bundle, instead of letting every match test fail mysteriously.
    @Test func brandDatabaseLoads() {
        #expect(BrandManager.shared.error == nil)
        #expect(BrandManager.shared.database != nil)
    }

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
