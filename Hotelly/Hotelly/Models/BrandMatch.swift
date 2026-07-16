//
//  BrandMatch.swift
//  Hotelly
//

import Foundation

/// A resolved hotel brand: the brand, its loyalty portfolio, and how
/// confident the match is (1.0 for exact ID lookups).
struct BrandMatch {
    let portfolio: BrandPortfolio
    let brand: HotelBrand
    let confidence: Double
}
