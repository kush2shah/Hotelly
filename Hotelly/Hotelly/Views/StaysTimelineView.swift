import SwiftUI
import SwiftData

/// Content of the persistent bottom sheet: the stays timeline.
/// Owns the inner NavigationStack; stay detail pushes inside it.
/// Passport/settings sheets are attached HERE (not on HomeMapView)
/// because a second modal can only be presented from within the
/// already-presented persistent sheet.
struct StaysTimelineView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \HotelStay.checkInDate, order: .reverse) private var stays: [HotelStay]
    @Binding var selectedStay: HotelStay?
    @Binding var showPassport: Bool
    @Binding var showSettings: Bool
    @State private var showSearch = false

    private var sections: TimelineSections {
        StatsCalculator.timeline(for: stays)
    }

    var body: some View {
        NavigationStack {
            Group {
                if stays.isEmpty {
                    emptyState
                } else {
                    timelineList
                }
            }
            .navigationTitle("Stays")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showSearch = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                    }
                    .accessibilityLabel("Add stay")
                }
            }
            .navigationDestination(item: $selectedStay) { stay in
                StayDetailView(stay: stay)
            }
        }
        .sheet(isPresented: $showSearch) {
            HotelSearchView()
        }
        .sheet(isPresented: $showPassport) {
            // Replaced with PassportView in Task 9.
            Text("Passport")
        }
        .sheet(isPresented: $showSettings) {
            // Replaced with SettingsView in Task 10.
            Text("Settings")
        }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "building.2")
                .font(.system(size: 48))
                .foregroundColor(.secondary)

            Text("No stays yet")
                .font(.headline)

            Text("Add your first hotel stay to start building your travel history")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)

            Button {
                showSearch = true
            } label: {
                Label("Find & Add Hotel", systemImage: "magnifyingglass")
            }
            .buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var timelineList: some View {
        // Compute once per render: repeated access would re-run the grouping
        // with a fresh Date() each time, risking inconsistent sections.
        let sections = self.sections

        return List {
            if !sections.upcoming.isEmpty {
                Section("Upcoming") {
                    staysSection(sections.upcoming)
                }
            }

            ForEach(sections.pastByYear, id: \.year) { group in
                Section(String(group.year)) {
                    staysSection(group.stays)
                }
            }
        }
        .listStyle(.insetGrouped)
    }

    private func staysSection(_ stays: [HotelStay]) -> some View {
        ForEach(stays) { stay in
            Button {
                // A detail-screen delete removes the model 0.5s after the
                // pop; the row is still visible in that window.
                guard !stay.isDeleted else { return }
                selectedStay = stay
            } label: {
                StayRow(stay: stay)
            }
            .buttonStyle(.plain)
        }
        .onDelete { offsets in
            for index in offsets {
                modelContext.delete(stays[index])
            }
        }
    }
}

// MARK: - Stay Row

struct StayRow: View {
    let stay: HotelStay

    private var dateRangeText: String {
        // Interval style adds the year automatically when it isn't the
        // current one ("Dec 30, 2026 – Jan 2, 2027" vs "Mar 9 – Mar 12").
        (stay.checkInDate..<stay.checkOutDate)
            .formatted(.interval.month(.abbreviated).day())
    }

    var body: some View {
        HStack(spacing: 12) {
            BrandAvatar(
                brand: stay.brandId.flatMap { BrandManager.shared.findBrand(byId: $0)?.brand },
                size: 44
            )

            VStack(alignment: .leading, spacing: 2) {
                Text(stay.name)
                    .font(.headline)
                    .lineLimit(1)

                Text(stay.city.isEmpty ? stay.country : stay.city)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .lineLimit(1)

                Text(dateRangeText)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            Text("\(stay.nights) night\(stay.nights == 1 ? "" : "s")")
                .font(.caption)
                .bold()
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color.accentColor.opacity(0.15))
                .foregroundColor(.accentColor)
                .clipShape(Capsule())
        }
        .padding(.vertical, 2)
    }
}
