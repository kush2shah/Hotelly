//
//  HotelSearchView.swift
//  Hotelly
//
//  Created on 2025-12-30.
//

import SwiftUI
import SwiftData
import MapKit

/// View for searching and selecting hotels
struct HotelSearchView: View {
    @StateObject private var searchService = HotelSearchService()
    @State private var searchQuery = ""
    @State private var selectedResult: HotelSearchResult?
    @State private var searchTask: Task<Void, Never>?

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Search bar
                searchBar

                // Results list
                if searchService.isSearching {
                    ProgressView("Searching...")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if searchService.searchResults.isEmpty && !searchQuery.isEmpty {
                    emptyState
                } else {
                    resultsList
                }
            }
            .navigationTitle("Find Hotel")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    // MARK: - Search Bar

    private var searchBar: some View {
        HStack {
            Image(systemName: "magnifyingglass")
                .foregroundColor(.secondary)

            TextField("Search by hotel name or location", text: $searchQuery)
                .textFieldStyle(.plain)
                .autocorrectionDisabled()
                .onChange(of: searchQuery) { _, newValue in
                    // Cancel any pending search
                    searchTask?.cancel()
                    
                    // Start a new debounced search
                    searchTask = Task {
                        // Debounce: wait 0.5 seconds
                        try? await Task.sleep(nanoseconds: 500_000_000)
                        
                        // Check if task was cancelled during sleep
                        guard !Task.isCancelled else { return }
                        
                        await searchService.searchHotels(query: newValue)
                    }
                }

            if !searchQuery.isEmpty {
                Button {
                    searchQuery = ""
                    searchTask?.cancel()
                    searchService.clearResults()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding()
        .background(Color(.systemGray6))
    }

    // MARK: - Results List

    private var resultsList: some View {
        List(searchService.searchResults) { result in
            Button {
                selectedResult = result
            } label: {
                HotelSearchResultRow(result: result)
            }
            .buttonStyle(.plain)
        }
        .listStyle(.plain)
        .sheet(item: $selectedResult) { result in
            HotelDetailSheet(result: result)
        }
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "building.2")
                .font(.system(size: 60))
                .foregroundColor(.secondary)

            Text("No hotels found")
                .font(.headline)

            Text("Try searching for a hotel name or location")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }
}

// MARK: - Search Result Row

struct HotelSearchResultRow: View {
    let result: HotelSearchResult

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            // Brand logo or placeholder
            brandLogo
                .frame(width: 50, height: 50)
                .background(Color(.systemGray5))
                .cornerRadius(8)

            // Hotel info
            VStack(alignment: .leading, spacing: 4) {
                Text(result.name)
                    .font(.headline)

                Text(result.address)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .lineLimit(2)

                if let brandMatch = result.brandMatch {
                    HStack(spacing: 4) {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                            .font(.caption)

                        Text(brandMatch.brand.name)
                            .font(.caption)
                            .foregroundColor(.green)

                        Text("• \(brandMatch.portfolio.name)")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                    .padding(.top, 2)
                }
            }

            Spacer()
        }
        .padding(.vertical, 8)
    }

    private var brandLogo: some View {
        Group {
            if let brandMatch = result.brandMatch {
                // TODO: Load actual logo from assets
                // For now, show colored rectangle with brand initials
                ZStack {
                    brandMatch.brand.colorPalette.primaryColor()

                    Text(brandInitials(brandMatch.brand.name))
                        .font(.headline)
                        .foregroundColor(.white)
                }
            } else {
                Image(systemName: "building.2")
                    .foregroundColor(.secondary)
            }
        }
    }

    private func brandInitials(_ name: String) -> String {
        let words = name.split(separator: " ")
        if words.count >= 2 {
            return String(words[0].prefix(1) + words[1].prefix(1)).uppercased()
        } else {
            return String(name.prefix(2)).uppercased()
        }
    }
}

// MARK: - Hotel Detail Sheet

struct HotelDetailSheet: View {
    let result: HotelSearchResult
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Brand section
                    if let brandMatch = result.brandMatch {
                        brandSection(brandMatch)
                    }

                    // Hotel details
                    detailsSection

                    // Actions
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

    private func brandSection(_ brandMatch: (portfolio: BrandPortfolio, brand: HotelBrand, confidence: Double)) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Brand")
                .font(.caption)
                .foregroundColor(.secondary)

            HStack {
                // TODO: Load actual logo
                Circle()
                    .fill(brandMatch.brand.colorPalette.primaryColor())
                    .frame(width: 60, height: 60)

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

            // Confidence indicator
            HStack {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundColor(.green)
                Text("Match confidence: \(Int(brandMatch.confidence * 100))%")
                    .font(.caption)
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

    private var actionButtons: some View {
        VStack(spacing: 12) {
            Button {
                addHotelToLog()
                dismiss()
            } label: {
                Text("Add to My Hotels")
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.accentColor)
                    .foregroundColor(.white)
                    .cornerRadius(10)
            }

            Button {
                // Open in Maps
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
}

#Preview {
    HotelSearchView()
}
