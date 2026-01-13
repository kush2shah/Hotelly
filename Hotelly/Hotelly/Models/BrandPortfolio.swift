//
//  BrandPortfolio.swift
//  Hotelly
//
//  Created on 2025-12-30.
//

import Foundation

/// Represents a hotel loyalty program/portfolio (e.g., Marriott Bonvoy, Hilton Honors)
struct BrandPortfolio: Codable, Identifiable, Hashable {
    let id: String
    let name: String
    let parentCompany: String?
    let website: String?
    let brands: [HotelBrand]

    enum CodingKeys: String, CodingKey {
        case id, name, parentCompany, website, brands
    }
}

/// Root structure for brands.json
struct BrandDatabase: Codable {
    let portfolios: [BrandPortfolio]
    let metadata: BrandMetadata

    struct BrandMetadata: Codable {
        let version: String
        let lastUpdated: String
        let totalPortfolios: Int
        let totalBrands: Int
        let description: String?
    }
}
