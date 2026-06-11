//
//  HotelSearchView.swift
//  Hotelly
//
//  Created on 2025-12-30.
//

import SwiftUI
import SwiftData
import MapKit
import CoreLocation

/// View for searching and selecting hotels
struct HotelSearchView: View {
    @StateObject private var searchService = HotelSearchService()
    @Environment(\.dismiss) private var dismiss
    @State private var searchQuery = ""
    @State private var selectedResult: HotelSearchResult?
    @State private var searchTask: Task<Void, Never>?

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Search bar
                searchBar

                // Results list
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
            }
            .navigationTitle("Find Hotel")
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
            // Saving should land the user back on the map, not the results
            // list — dismissing this view tears down both sheets.
            HotelDetailSheet(result: result, onSaved: { dismiss() })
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

    // MARK: - Error State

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
                searchTask?.cancel()
                searchTask = Task {
                    await searchService.searchHotels(query: searchQuery)
                }
            }
            .buttonStyle(.borderedProminent)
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
            BrandAvatar(brand: result.brandMatch?.brand, size: 50)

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
}

// MARK: - Hotel Detail Sheet

struct HotelDetailSheet: View {
    let result: HotelSearchResult
    /// Called after a successful save; the presenter uses it to close the
    /// whole add flow rather than just this confirm sheet.
    var onSaved: (() -> Void)?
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
                    .disabled(isSaving)
                }
            }
        }
        // Once the save started, leaving the sheet must not race it.
        .interactiveDismissDisabled(isSaving)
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
                    if let onSaved {
                        onSaved()
                    } else {
                        dismiss()
                    }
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
            if let placemark = await Self.reverseGeocode(location, timeout: .seconds(5)) {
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
            checkInDate: HotelStay.noon(of: checkInDate),
            checkOutDate: HotelStay.noon(of: checkOutDate)
        )

        modelContext.insert(hotelStay)
    }

    /// Reverse geocoding can hang for tens of seconds on a bad connection;
    /// the save must not. The stay keeps empty city/country on timeout.
    private static func reverseGeocode(_ location: CLLocation, timeout: Duration) async -> CLPlacemark? {
        await withTaskGroup(of: CLPlacemark?.self) { group in
            group.addTask {
                try? await CLGeocoder().reverseGeocodeLocation(location).first
            }
            group.addTask {
                try? await Task.sleep(for: timeout)
                return nil
            }
            let first = await group.next() ?? nil
            group.cancelAll()
            return first
        }
    }
}

#Preview {
    HotelSearchView()
}
