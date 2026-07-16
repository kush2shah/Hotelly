import SwiftUI
import SwiftData
import Charts

/// Passport: lifetime travel stats over completed stays.
struct PassportView: View {
    @Environment(\.dismiss) private var dismiss
    @Query private var stays: [HotelStay]

    private var stats: PassportStats {
        StatsCalculator.passport(for: stays)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                // Compute once per render.
                let stats = self.stats

                VStack(alignment: .leading, spacing: 24) {
                    countersGrid(stats)

                    if stats.totalStays == 0 {
                        Text("Your passport fills in after your first completed stay — upcoming trips count once you've checked out.")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: .infinity)
                    }

                    if !stats.nightsByYear.isEmpty {
                        nightsChart(stats)
                    }

                    if !stats.topBrands.isEmpty {
                        breakdown("Top Brands", items: stats.topBrands, label: { brandName(for: $0) })
                    }

                    if !stats.topPortfolios.isEmpty {
                        breakdown("Top Programs", items: stats.topPortfolios, label: { portfolioName(for: $0) })
                    }

                    if !stats.topCities.isEmpty {
                        breakdown("Top Cities", items: stats.topCities) { $0 }
                    }
                }
                .padding()
            }
            .navigationTitle("Passport")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }

    private func countersGrid(_ stats: PassportStats) -> some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 12) {
            counter("Nights", stats.totalNights)
            counter("Stays", stats.totalStays)
            counter("Hotels", stats.uniqueHotels)
            counter("Cities", stats.uniqueCities)
            counter("Countries", stats.uniqueCountries)
            counter("Brands", stats.uniqueBrands)
        }
    }

    private func counter(_ label: String, _ value: Int) -> some View {
        VStack(spacing: 4) {
            Text("\(value)")
                .font(.title)
                .bold()
            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(Color(.systemGray6))
        .cornerRadius(12)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(value) \(label)")
    }

    private func nightsChart(_ stats: PassportStats) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Nights per Year")
                .font(.headline)

            Chart(stats.nightsByYear, id: \.year) { item in
                BarMark(
                    x: .value("Year", String(item.year)),
                    y: .value("Nights", item.nights)
                )
                .foregroundStyle(Color.accentColor)
                .cornerRadius(4)
            }
            .frame(height: 180)
        }
    }

    private func breakdown(
        _ title: String,
        items: [CountedKey],
        label: @escaping (String) -> String
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.headline)

            ForEach(items, id: \.key) { item in
                HStack {
                    Text(label(item.key))
                    Spacer()
                    Text("\(item.nights) night\(item.nights == 1 ? "" : "s")")
                        .foregroundColor(.secondary)
                }
                .font(.subheadline)
                .padding(.vertical, 4)
                // One element per row: "Park Hyatt, 12 nights".
                .accessibilityElement(children: .combine)
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }

    private func brandName(for id: String) -> String {
        BrandManager.shared.findBrand(byId: id)?.brand.name ?? id
    }

    private func portfolioName(for id: String) -> String {
        BrandManager.shared.findPortfolio(byId: id)?.name ?? id
    }
}

#Preview {
    PassportView()
        .modelContainer(for: HotelStay.self, inMemory: true)
}
