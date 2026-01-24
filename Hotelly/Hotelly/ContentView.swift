//
//  ContentView.swift
//  Hotelly
//
//  Created by Kush Shah on 12/30/25.
//

import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var hotelStays: [HotelStay]
    @State private var showHotelSearch = false
    @State private var showHotelsList = false
    @State private var showCitiesList = false

    private var totalHotels: Int {
        hotelStays.count
    }

    private var uniqueCities: Int {
        Set(hotelStays.map { $0.city }).count
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                // Header
                VStack(spacing: 8) {
                    Image(systemName: "building.2.fill")
                        .font(.system(size: 60))
                        .foregroundColor(.accentColor)

                    Text("Hotel Logger")
                        .font(.largeTitle)
                        .bold()

                    Text("Track your hotel stays")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .padding(.top, 40)

                Spacer()

                // Stats - each tappable to its own view
                VStack(spacing: 16) {
                    Button {
                        showHotelsList = true
                    } label: {
                        StatRow(icon: "bed.double.fill", label: "Hotels Logged", value: "\(totalHotels)", showChevron: true)
                    }
                    .buttonStyle(.plain)

                    Button {
                        showCitiesList = true
                    } label: {
                        StatRow(icon: "globe", label: "Cities Visited", value: "\(uniqueCities)", showChevron: true)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal)

                Spacer()

                // Action button
                Button {
                    showHotelSearch = true
                } label: {
                    HStack {
                        Image(systemName: "magnifyingglass")
                        Text("Find & Add Hotel")
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.accentColor)
                    .foregroundColor(.white)
                    .cornerRadius(12)
                }
                .padding(.horizontal)
                .padding(.bottom, 40)
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        // TODO: Show settings
                    } label: {
                        Image(systemName: "gear")
                    }
                }
            }
            .sheet(isPresented: $showHotelSearch) {
                HotelSearchView()
            }
            .navigationDestination(isPresented: $showHotelsList) {
                HotelStaysListView()
            }
            .navigationDestination(isPresented: $showCitiesList) {
                CitiesListView()
            }
        }
    }
}

// MARK: - Helper Views

struct StatRow: View {
    let icon: String
    let label: String
    let value: String
    var showChevron: Bool = false

    var body: some View {
        HStack {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(.accentColor)
                .frame(width: 40)

            Text(label)
                .font(.body)

            Spacer()

            Text(value)
                .font(.title3)
                .bold()

            if showChevron {
                Image(systemName: "chevron.right")
                    .foregroundColor(.secondary)
                    .font(.caption)
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(10)
    }
}

#Preview {
    ContentView()
        .modelContainer(for: HotelStay.self, inMemory: true)
}
