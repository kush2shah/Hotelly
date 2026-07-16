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
            error = nil
            isSearching = false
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

            // Superseded by a newer search; let that one publish state.
            guard !Task.isCancelled else { return }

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
                }

            searchResults = results
            isSearching = false

        } catch {
            // Cancellation means a newer search took over — don't flash its
            // failure at the user.
            guard !Task.isCancelled, !(error is CancellationError) else { return }
            self.error = error
            searchResults = []
            isSearching = false
        }
    }

    /// Format address from map item using iOS 26+ API
    private func formatAddress(from mapItem: MKMapItem) -> String {
        // Use the new MKAddress API available in iOS 26+
        // MKAddress provides fullAddress (non-optional) and shortAddress (optional) string properties
        if let address = mapItem.address {
            // Prefer fullAddress for complete address information
            if !address.fullAddress.isEmpty {
                return address.fullAddress
            }
            // Fall back to shortAddress if fullAddress is empty
            if let shortAddress = address.shortAddress, !shortAddress.isEmpty {
                return shortAddress
            }
        }

        return mapItem.name ?? "Unknown location"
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
    let city: String
    let country: String
    let coordinate: CLLocationCoordinate2D
    let phoneNumber: String?
    let url: URL?
    let brandMatch: BrandMatch?
}
