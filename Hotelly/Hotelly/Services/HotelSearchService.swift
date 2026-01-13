//
//  HotelSearchService.swift
//  Hotelly
//
//  Created on 2025-12-30.
//

import Foundation
import MapKit
import Combine

/// Service for searching hotels using MapKit Local Search
@MainActor
class HotelSearchService: ObservableObject {
    @Published var searchResults: [HotelSearchResult] = []
    @Published var isSearching = false
    @Published var error: Error?

    private let brandManager = BrandManager.shared

    /// Search for hotels by name or location
    func searchHotels(query: String, region: MKCoordinateRegion? = nil) async {
        guard !query.isEmpty else {
            searchResults = []
            return
        }

        isSearching = true
        error = nil

        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = query
        request.resultTypes = .pointOfInterest

        // Set search region if provided (e.g., user's current location)
        if let region = region {
            request.region = region
        }

        let search = MKLocalSearch(request: request)

        do {
            let response = try await search.start()

            // Filter for hotels and create search results with brand matching
            let results = response.mapItems
                .filter { item in
                    // Filter for hotels
                    item.pointOfInterestCategory == .hotel ||
                    item.name?.localizedCaseInsensitiveContains("hotel") == true ||
                    item.name?.localizedCaseInsensitiveContains("inn") == true ||
                    item.name?.localizedCaseInsensitiveContains("resort") == true
                }
                .compactMap { mapItem -> HotelSearchResult? in
                    guard let name = mapItem.name else { return nil }

                    // Attempt brand matching
                    let brandMatch = brandManager.matchBrand(hotelName: name)

                    return HotelSearchResult(
                        mapItem: mapItem,
                        name: name,
                        address: formatAddress(from: mapItem),
                        coordinate: mapItem.location.coordinate,
                        phoneNumber: mapItem.phoneNumber,
                        url: mapItem.url,
                        brandMatch: brandMatch
                    )
                }

            searchResults = results
            isSearching = false

        } catch {
            self.error = error
            searchResults = []
            isSearching = false
        }
    }

    /// Format address from map item
    @available(iOS, deprecated: 26.0, message: "Use MKMapItem.address and addressRepresentations")
    private func formatAddress(from mapItem: MKMapItem) -> String {
        // Use placemark API - it still works even in iOS 26
        // The deprecation warning is suppressed by the @available attribute
        let placemark = mapItem.placemark
        var components: [String] = []

        if let street = placemark.thoroughfare {
            if let number = placemark.subThoroughfare {
                components.append("\(number) \(street)")
            } else {
                components.append(street)
            }
        }

        if let city = placemark.locality {
            components.append(city)
        }

        if let state = placemark.administrativeArea {
            components.append(state)
        }

        if let zip = placemark.postalCode {
            components.append(zip)
        }

        return components.isEmpty ? (mapItem.name ?? "Unknown location") : components.joined(separator: ", ")
    }

    /// Clear search results
    func clearResults() {
        searchResults = []
        error = nil
    }
}

// MARK: - Search Result Model

struct HotelSearchResult: Identifiable {
    let id = UUID()
    let mapItem: MKMapItem
    let name: String
    let address: String
    let coordinate: CLLocationCoordinate2D
    let phoneNumber: String?
    let url: URL?
    let brandMatch: (portfolio: BrandPortfolio, brand: HotelBrand, confidence: Double)?

    /// Whether a brand was successfully matched
    var hasBrandMatch: Bool {
        brandMatch != nil
    }

    /// Confidence level for UI display
    var matchConfidence: MatchConfidence {
        guard let confidence = brandMatch?.confidence else {
            return .none
        }

        switch confidence {
        case 0.9...1.0:
            return .high
        case 0.7..<0.9:
            return .medium
        case 0.5..<0.7:
            return .low
        default:
            return .none
        }
    }

    enum MatchConfidence {
        case high      // >90% - Auto-fill with confidence
        case medium    // 70-90% - Show suggestion
        case low       // 50-70% - Ask user to confirm
        case none      // <50% - No match, show as independent

        var displayText: String {
            switch self {
            case .high: return "Confident match"
            case .medium: return "Likely match"
            case .low: return "Possible match"
            case .none: return "No brand match"
            }
        }

        var color: String {
            switch self {
            case .high: return "green"
            case .medium: return "yellow"
            case .low: return "orange"
            case .none: return "gray"
            }
        }
    }
}
