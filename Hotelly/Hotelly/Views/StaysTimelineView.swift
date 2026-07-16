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
    @Binding var sheetDetent: PresentationDetent
    @State private var showSearch = false

    /// Above this content height the sheet is past the 96pt collapsed
    /// detent and on its way to .medium.
    private static let collapsedThreshold: CGFloat = 150

    private var sections: TimelineSections {
        StatsCalculator.timeline(for: stays)
    }

    var body: some View {
        // The sheet lays its content out at the *current* detent height, so
        // at the 96pt collapsed detent the centered empty state and the list
        // would be squeezed/clipped. Below the threshold, swap in a
        // purpose-built one-row bar instead (crossfading during the drag).
        GeometryReader { geo in
            let isCollapsed = geo.size.height < Self.collapsedThreshold

            ZStack(alignment: .top) {
                navigationContent
                    .opacity(isCollapsed ? 0 : 1)
                    .allowsHitTesting(!isCollapsed)

                if isCollapsed {
                    collapsedBar
                }
            }
            .animation(.easeInOut(duration: 0.15), value: isCollapsed)
        }
        .sheet(isPresented: $showSearch) {
            HotelSearchView()
        }
        .sheet(isPresented: $showPassport) {
            PassportView()
        }
        .sheet(isPresented: $showSettings) {
            SettingsView()
        }
    }

    private var navigationContent: some View {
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
    }

    // MARK: - Collapsed bar

    private var collapsedBar: some View {
        Button(action: collapsedBarAction) {
            HStack(spacing: 12) {
                if let next = sections.upcoming.first {
                    BrandAvatar(
                        brand: next.brandId.flatMap { BrandManager.shared.findBrand(byId: $0)?.brand },
                        size: 40
                    )
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Next stay")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text(next.name)
                            .font(.headline)
                            .lineLimit(1)
                    }
                    Spacer()
                    Text(next.checkInDate.formatted(.dateTime.month(.abbreviated).day()))
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                } else if stays.isEmpty {
                    Image(systemName: "building.2")
                        .font(.title3)
                        .foregroundColor(.secondary)
                        .frame(width: 40)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("No stays yet")
                            .font(.headline)
                        Text("Add your first hotel")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                    Image(systemName: "plus.circle.fill")
                        .font(.title2)
                        .foregroundColor(.accentColor)
                } else {
                    Image(systemName: "bed.double.fill")
                        .font(.title3)
                        .foregroundColor(.secondary)
                        .frame(width: 40)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Stays")
                            .font(.headline)
                        Text(summaryText)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                    Image(systemName: "chevron.up")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
            }
            .padding(.horizontal, 20)
            // Center within the collapsed detent height; a fixed frame keeps
            // the bar from drifting while the sheet is dragged upward.
            .frame(height: 96)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(collapsedBarAccessibilityLabel)
        .accessibilityHint("Expands the stays list")
    }

    private var summaryText: String {
        let nights = stays.reduce(0) { $0 + $1.nights }
        return "\(stays.count) stay\(stays.count == 1 ? "" : "s") · \(nights) night\(nights == 1 ? "" : "s")"
    }

    private var collapsedBarAccessibilityLabel: String {
        if let next = sections.upcoming.first {
            return "Next stay: \(next.name)"
        }
        return stays.isEmpty ? "No stays yet. Add your first hotel" : summaryText
    }

    private func collapsedBarAction() {
        if let next = sections.upcoming.first {
            // Selecting raises the sheet and flies the map (HomeMapView).
            selectedStay = next
        } else if stays.isEmpty {
            sheetDetent = .medium
            showSearch = true
        } else {
            sheetDetent = .medium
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
