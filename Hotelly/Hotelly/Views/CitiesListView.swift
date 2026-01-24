//
//  CitiesListView.swift
//  Hotelly
//
//  Created on 2025-01-13.
//

import SwiftUI
import SwiftData
import MapKit

/// View displaying cities with logged hotel stays
struct CitiesListView: View {
    @Query(sort: \HotelStay.city) private var hotelStays: [HotelStay]
    @State private var selectedCity: String?

    private var citiesWithCounts: [(city: String, count: Int)] {
        let grouped = Dictionary(grouping: hotelStays) { $0.city }
        return grouped.map { (city: $0.key, count: $0.value.count) }
            .sorted { $0.count > $1.count }
    }

    var body: some View {
        Group {
            if citiesWithCounts.isEmpty {
                emptyState
            } else {
                citiesList
            }
        }
        .navigationTitle("Cities")
        .navigationBarTitleDisplayMode(.large)
        .navigationDestination(item: $selectedCity) { city in
            CityDetailView(city: city)
        }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "globe")
                .font(.system(size: 60))
                .foregroundColor(.secondary)

            Text("No cities yet")
                .font(.headline)

            Text("Add hotels to see the cities you've visited")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var citiesList: some View {
        List {
            ForEach(citiesWithCounts, id: \.city) { item in
                Button {
                    selectedCity = item.city
                } label: {
                    HStack {
                        Image(systemName: "building.2.fill")
                            .foregroundColor(.accentColor)
                            .frame(width: 30)

                        VStack(alignment: .leading) {
                            Text(item.city)
                                .font(.headline)

                            Text("\(item.count) hotel\(item.count == 1 ? "" : "s")")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }

                        Spacer()

                        Image(systemName: "chevron.right")
                            .foregroundColor(.secondary)
                            .font(.caption)
                    }
                    .padding(.vertical, 4)
                }
                .buttonStyle(.plain)
            }
        }
        .listStyle(.plain)
    }
}

// MARK: - City Detail View

struct CityDetailView: View {
    let city: String
    @Query private var allStays: [HotelStay]

    private var staysInCity: [HotelStay] {
        allStays.filter { $0.city == city }
    }

    private var mapRegion: MKCoordinateRegion {
        guard !staysInCity.isEmpty else {
            return MKCoordinateRegion(
                center: CLLocationCoordinate2D(latitude: 0, longitude: 0),
                span: MKCoordinateSpan(latitudeDelta: 0.1, longitudeDelta: 0.1)
            )
        }

        let latitudes = staysInCity.map { $0.latitude }
        let longitudes = staysInCity.map { $0.longitude }

        let minLat = latitudes.min() ?? 0
        let maxLat = latitudes.max() ?? 0
        let minLon = longitudes.min() ?? 0
        let maxLon = longitudes.max() ?? 0

        let center = CLLocationCoordinate2D(
            latitude: (minLat + maxLat) / 2,
            longitude: (minLon + maxLon) / 2
        )

        let span = MKCoordinateSpan(
            latitudeDelta: max(0.02, (maxLat - minLat) * 1.5),
            longitudeDelta: max(0.02, (maxLon - minLon) * 1.5)
        )

        return MKCoordinateRegion(center: center, span: span)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                // Map showing all hotels in the city
                Map(initialPosition: .region(mapRegion)) {
                    ForEach(staysInCity) { stay in
                        Marker(stay.name, coordinate: stay.coordinate)
                    }
                }
                .mapStyle(.standard(elevation: .realistic))
                .frame(height: 250)

                // Hotels list
                VStack(alignment: .leading, spacing: 16) {
                    Text("\(staysInCity.count) Hotel\(staysInCity.count == 1 ? "" : "s")")
                        .font(.headline)
                        .padding(.horizontal)
                        .padding(.top)

                    ForEach(staysInCity) { stay in
                        CityHotelRow(stay: stay)
                            .padding(.horizontal)
                    }
                }
                .padding(.bottom)
            }
        }
        .navigationTitle(city)
        .navigationBarTitleDisplayMode(.large)
    }
}

// MARK: - City Hotel Row

struct CityHotelRow: View {
    let stay: HotelStay
    @State private var brandMatch: (portfolio: BrandPortfolio, brand: HotelBrand)?

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            // Brand indicator
            brandIndicator
                .frame(width: 44, height: 44)
                .background(Color(.systemGray5))
                .cornerRadius(8)

            VStack(alignment: .leading, spacing: 2) {
                Text(stay.name)
                    .font(.subheadline)
                    .fontWeight(.medium)

                Text(stay.stayDate, style: .date)
                    .font(.caption)
                    .foregroundColor(.secondary)

                if let brand = brandMatch?.brand {
                    Text(brand.name)
                        .font(.caption2)
                        .foregroundColor(.green)
                }
            }

            Spacer()
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(10)
        .onAppear {
            loadBrandMatch()
        }
    }

    private var brandIndicator: some View {
        Group {
            if let brand = brandMatch?.brand {
                ZStack {
                    brand.colorPalette.primaryColor()
                    Text(brandInitials(brand.name))
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                }
            } else {
                Image(systemName: "building.2")
                    .foregroundColor(.secondary)
            }
        }
    }

    private func loadBrandMatch() {
        guard let brandId = stay.brandId else { return }
        brandMatch = BrandManager.shared.findBrand(byId: brandId)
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

#Preview {
    NavigationStack {
        CitiesListView()
    }
    .modelContainer(for: HotelStay.self, inMemory: true)
}
