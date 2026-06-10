//
//  BrandManager.swift
//  Hotelly
//
//  Created on 2025-12-30.
//

import Foundation
import Combine

/// Manages hotel brand data, logo loading, and brand matching
@MainActor
class BrandManager: ObservableObject {
    @Published var database: BrandDatabase?
    @Published var isLoading = false
    @Published var error: Error?

    static let shared = BrandManager()

    private init() {
        loadBrandDatabase()
    }

    /// Load brands.json from app bundle
    func loadBrandDatabase() {
        isLoading = true

        // Synchronized file groups flatten resources into the bundle root;
        // check the nested path too in case the layout becomes a folder reference.
        guard let url = Bundle.main.url(forResource: "brands", withExtension: "json")
                ?? Bundle.main.url(forResource: "brands", withExtension: "json", subdirectory: "Resources/BrandData") else {
            error = BrandError.fileNotFound
            isLoading = false
            return
        }

        do {
            let data = try Data(contentsOf: url)
            let decoder = JSONDecoder()
            database = try decoder.decode(BrandDatabase.self, from: data)
            isLoading = false
        } catch {
            self.error = error
            isLoading = false
        }
    }

    /// Get all brands flattened across all portfolios
    func getAllBrands() -> [HotelBrand] {
        database?.portfolios.flatMap { $0.brands } ?? []
    }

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

    /// Fuzzy match a hotel name to a brand
    /// Returns best match with confidence score (0.0 to 1.0)
    func matchBrand(hotelName: String) -> BrandMatch? {
        guard let database = database else { return nil }

        let normalizedName = hotelName.lowercased()
        var bestMatch: (BrandPortfolio, HotelBrand, Double)?

        for portfolio in database.portfolios {
            for brand in portfolio.brands {
                // Check exact brand name match
                if normalizedName.contains(brand.name.lowercased()) {
                    let confidence = calculateConfidence(hotelName: normalizedName, brandName: brand.name.lowercased())
                    if bestMatch == nil || confidence > bestMatch!.2 {
                        bestMatch = (portfolio, brand, confidence)
                    }
                }

                // Check aliases
                for alias in brand.searchAliases {
                    if normalizedName.contains(alias.lowercased()) {
                        let confidence = calculateConfidence(hotelName: normalizedName, brandName: alias.lowercased())
                        if bestMatch == nil || confidence > bestMatch!.2 {
                            bestMatch = (portfolio, brand, confidence)
                        }
                    }
                }
            }
        }

        // Only return matches with >50% confidence
        if let match = bestMatch, match.2 > 0.5 {
            return BrandMatch(portfolio: match.0, brand: match.1, confidence: match.2)
        }

        return nil
    }

    /// Calculate confidence score for brand matching
    private func calculateConfidence(hotelName: String, brandName: String) -> Double {
        // Simple word-based matching
        let hotelWords = Set(hotelName.split(separator: " ").map(String.init))
        let brandWords = Set(brandName.split(separator: " ").map(String.init))

        let matchingWords = hotelWords.intersection(brandWords).count
        let totalWords = brandWords.count

        guard totalWords > 0 else { return 0.0 }

        // Base confidence on word overlap
        let baseConfidence = Double(matchingWords) / Double(totalWords)

        // Bonus for exact substring match
        let exactMatchBonus = hotelName.contains(brandName) ? 0.2 : 0.0

        return min(1.0, baseConfidence + exactMatchBonus)
    }

}

enum BrandError: LocalizedError {
    case fileNotFound
    case decodingError
    case invalidData

    var errorDescription: String? {
        switch self {
        case .fileNotFound:
            return "Brand database file not found"
        case .decodingError:
            return "Failed to decode brand database"
        case .invalidData:
            return "Invalid brand data format"
        }
    }
}

