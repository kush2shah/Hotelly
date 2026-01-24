//
//  HotelStaysListView.swift
//  Hotelly
//
//  Created on 2025-01-13.
//

import SwiftUI
import SwiftData
import MapKit

/// View displaying all logged hotel stays
struct HotelStaysListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \HotelStay.stayDate, order: .reverse) private var hotelStays: [HotelStay]
    @State private var selectedStay: HotelStay?

    var body: some View {
        Group {
            if hotelStays.isEmpty {
                emptyState
            } else {
                staysList
            }
        }
        .navigationTitle("My Hotels")
        .navigationBarTitleDisplayMode(.large)
        .sheet(item: $selectedStay) { stay in
            HotelStayDetailView(stay: stay)
        }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "building.2")
                .font(.system(size: 60))
                .foregroundColor(.secondary)

            Text("No hotels logged yet")
                .font(.headline)

            Text("Search for hotels and add them to start tracking your stays")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var staysList: some View {
        List {
            ForEach(hotelStays) { stay in
                Button {
                    selectedStay = stay
                } label: {
                    HotelStayRow(stay: stay)
                }
                .buttonStyle(.plain)
            }
            .onDelete(perform: deleteStays)
        }
        .listStyle(.plain)
    }

    private func deleteStays(at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(hotelStays[index])
        }
    }
}

// MARK: - Hotel Stay Row

struct HotelStayRow: View {
    let stay: HotelStay
    @State private var brandMatch: (portfolio: BrandPortfolio, brand: HotelBrand)?

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            // Brand indicator
            brandIndicator
                .frame(width: 50, height: 50)
                .background(Color(.systemGray5))
                .cornerRadius(8)

            // Stay info
            VStack(alignment: .leading, spacing: 4) {
                Text(stay.name)
                    .font(.headline)

                Text(stay.city)
                    .font(.subheadline)
                    .foregroundColor(.secondary)

                Text(stay.stayDate, style: .date)
                    .font(.caption)
                    .foregroundColor(.secondary)

                if let brand = brandMatch?.brand {
                    Text(brand.name)
                        .font(.caption)
                        .foregroundColor(.green)
                }
            }

            Spacer()

            Image(systemName: "chevron.right")
                .foregroundColor(.secondary)
                .font(.caption)
        }
        .padding(.vertical, 4)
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
                        .font(.headline)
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

// MARK: - Hotel Stay Detail View

struct HotelStayDetailView: View {
    let stay: HotelStay
    @Environment(\.dismiss) private var dismiss
    @State private var brandMatch: (portfolio: BrandPortfolio, brand: HotelBrand)?
    @State private var lookAroundScene: MKLookAroundScene?
    @State private var isLoadingLookAround = true

    private var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: stay.latitude, longitude: stay.longitude)
    }

    private var region: MKCoordinateRegion {
        MKCoordinateRegion(
            center: coordinate,
            span: MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
        )
    }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 0) {
                    // Map with Look Around
                    mapSection

                    VStack(alignment: .leading, spacing: 20) {
                        // Brand info
                        if let brandMatch = brandMatch {
                            brandSection(brandMatch)
                        }

                        // Hotel details
                        detailsSection

                        // Actions
                        actionsSection
                    }
                    .padding()
                }
            }
            .navigationTitle(stay.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
            .onAppear {
                loadBrandMatch()
                loadLookAround()
            }
        }
    }

    private var mapSection: some View {
        ZStack {
            // Map
            Map(initialPosition: .region(region)) {
                Marker(stay.name, coordinate: coordinate)
            }
            .mapStyle(.standard(elevation: .realistic))
            .frame(height: 200)

            // Look Around preview overlay
            if let scene = lookAroundScene {
                VStack {
                    Spacer()
                    HStack {
                        Spacer()
                        LookAroundPreview(initialScene: scene)
                            .frame(width: 120, height: 90)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                            .shadow(radius: 4)
                            .padding(8)
                    }
                }
            }
        }
    }

    private func brandSection(_ brandMatch: (portfolio: BrandPortfolio, brand: HotelBrand)) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Brand")
                .font(.caption)
                .foregroundColor(.secondary)

            HStack {
                ZStack {
                    Circle()
                        .fill(brandMatch.brand.colorPalette.primaryColor())
                        .frame(width: 50, height: 50)

                    Text(brandInitials(brandMatch.brand.name))
                        .font(.headline)
                        .foregroundColor(.white)
                }

                VStack(alignment: .leading) {
                    Text(brandMatch.brand.name)
                        .font(.headline)

                    Text(brandMatch.portfolio.name)
                        .font(.subheadline)
                        .foregroundColor(.secondary)

                    Text(brandMatch.brand.tier.displayName)
                        .font(.caption)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(Color(.systemGray5))
                        .cornerRadius(4)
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
                Label(stay.address, systemImage: "mappin.and.ellipse")

                HStack {
                    Image(systemName: "calendar")
                    Text(stay.stayDate, style: .date)
                }

                if let phone = stay.phoneNumber {
                    Label(phone, systemImage: "phone")
                }

                if let website = stay.websiteURL {
                    Label(website, systemImage: "link")
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
            }
            .font(.subheadline)
        }
    }

    private var actionsSection: some View {
        VStack(spacing: 12) {
            Button {
                openInMaps()
            } label: {
                Label("Open in Maps", systemImage: "map")
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.accentColor)
                    .foregroundColor(.white)
                    .cornerRadius(10)
            }

            if let phone = stay.phoneNumber {
                Button {
                    callHotel(phone)
                } label: {
                    Label("Call Hotel", systemImage: "phone")
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color(.systemGray5))
                        .foregroundColor(.primary)
                        .cornerRadius(10)
                }
            }

            if let website = stay.websiteURL, let url = URL(string: website) {
                Link(destination: url) {
                    Label("Visit Website", systemImage: "safari")
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color(.systemGray5))
                        .foregroundColor(.primary)
                        .cornerRadius(10)
                }
            }
        }
    }

    private func loadBrandMatch() {
        guard let brandId = stay.brandId else { return }
        brandMatch = BrandManager.shared.findBrand(byId: brandId)
    }

    private func loadLookAround() {
        Task {
            let request = MKLookAroundSceneRequest(coordinate: coordinate)
            lookAroundScene = try? await request.scene
            isLoadingLookAround = false
        }
    }

    private func openInMaps() {
        let placemark = MKPlacemark(coordinate: coordinate)
        let mapItem = MKMapItem(placemark: placemark)
        mapItem.name = stay.name
        mapItem.openInMaps()
    }

    private func callHotel(_ phone: String) {
        let cleaned = phone.replacingOccurrences(of: "[^0-9+]", with: "", options: .regularExpression)
        if let url = URL(string: "tel://\(cleaned)") {
            UIApplication.shared.open(url)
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

#Preview {
    NavigationView {
        HotelStaysListView()
    }
    .modelContainer(for: HotelStay.self, inMemory: true)
}
