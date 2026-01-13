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
    @Query private var items: [Item]
    @State private var showHotelSearch = false

    var body: some View {
        NavigationView {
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

                // Stats (placeholder)
                VStack(spacing: 16) {
                    StatRow(icon: "bed.double.fill", label: "Hotels Logged", value: "0")
                    StatRow(icon: "globe", label: "Cities Visited", value: "0")
                    StatRow(icon: "moon.fill", label: "Nights Stayed", value: "0")
                }
                .padding(.horizontal)

                Spacer()

                // Action buttons
                VStack(spacing: 12) {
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

                    Button {
                        // TODO: Show manual entry form
                    } label: {
                        HStack {
                            Image(systemName: "plus.circle")
                            Text("Add Manually")
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color(.systemGray5))
                        .foregroundColor(.primary)
                        .cornerRadius(12)
                    }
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
        }
    }
}

// MARK: - Helper Views

struct StatRow: View {
    let icon: String
    let label: String
    let value: String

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
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(10)
    }
}

#Preview {
    ContentView()
        .modelContainer(for: Item.self, inMemory: true)
}
