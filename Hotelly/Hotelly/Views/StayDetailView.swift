import SwiftUI
import SwiftData
import MapKit

/// Detail + edit screen for a logged stay. Pushed inside the timeline
/// sheet's NavigationStack.
struct StayDetailView: View {
    @Bindable var stay: HotelStay
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @State private var isEditing = false

    private var brandMatch: BrandMatch? {
        guard let brandId = stay.brandId else { return nil }
        return BrandManager.shared.findBrand(byId: brandId)
    }

    /// DatePicker bindings that persist noon-normalized dates, keeping the
    /// store consistent with the add flow (see HotelStay.noon).
    private var checkInBinding: Binding<Date> {
        Binding(
            get: { stay.checkInDate },
            set: { stay.checkInDate = HotelStay.noon(of: $0) }
        )
    }

    private var checkOutBinding: Binding<Date> {
        Binding(
            get: { stay.checkOutDate },
            set: { stay.checkOutDate = HotelStay.noon(of: $0) }
        )
    }

    var body: some View {
        List {
            Section {
                HStack(spacing: 12) {
                    BrandAvatar(brand: brandMatch?.brand, size: 50)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(stay.name)
                            .font(.headline)

                        if let brandMatch {
                            Text("\(brandMatch.brand.name) · \(brandMatch.portfolio.name)")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }

                        Text(stay.address)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }

            Section("Stay") {
                if isEditing {
                    DatePicker("Check-in", selection: checkInBinding, displayedComponents: .date)
                    DatePicker(
                        "Check-out",
                        selection: checkOutBinding,
                        in: Calendar.current.date(byAdding: .day, value: 1, to: stay.checkInDate)!...,
                        displayedComponents: .date
                    )
                } else {
                    LabeledContent("Check-in") {
                        Text(stay.checkInDate, style: .date)
                    }
                    LabeledContent("Check-out") {
                        Text(stay.checkOutDate, style: .date)
                    }
                }
                LabeledContent("Nights", value: "\(stay.nights)")
            }

            Section("Rating") {
                ratingStars
            }

            Section("Notes") {
                if isEditing {
                    TextField("Notes", text: notesBinding, axis: .vertical)
                        .lineLimit(3...8)
                } else if let notes = stay.notes, !notes.isEmpty {
                    Text(notes)
                } else {
                    Text("No notes")
                        .foregroundColor(.secondary)
                }
            }

            Section {
                Button {
                    openInMaps()
                } label: {
                    Label("Open in Maps", systemImage: "map")
                }

                if let phone = stay.phoneNumber {
                    Button {
                        callHotel(phone)
                    } label: {
                        Label("Call Hotel", systemImage: "phone")
                    }
                }

                if let website = stay.websiteURL, let url = URL(string: website) {
                    Link(destination: url) {
                        Label("Visit Website", systemImage: "safari")
                    }
                }
            }

            Section {
                Button(role: .destructive) {
                    deleteStay()
                } label: {
                    Label("Delete Stay", systemImage: "trash")
                }
            }
        }
        .navigationTitle(stay.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(isEditing ? "Done" : "Edit") {
                    isEditing.toggle()
                }
            }
        }
        .onChange(of: stay.checkInDate) { _, newValue in
            if stay.checkOutDate <= newValue {
                stay.checkOutDate = HotelStay.noon(
                    of: Calendar.current.date(byAdding: .day, value: 1, to: newValue) ?? newValue)
            }
        }
    }

    private var notesBinding: Binding<String> {
        Binding(
            get: { stay.notes ?? "" },
            set: { stay.notes = $0.isEmpty ? nil : $0 }
        )
    }

    private var ratingStars: some View {
        HStack(spacing: 8) {
            ForEach(1...5, id: \.self) { star in
                Image(systemName: star <= (stay.rating ?? 0) ? "star.fill" : "star")
                    .foregroundColor(star <= (stay.rating ?? 0) ? .yellow : .secondary)
                    .onTapGesture {
                        guard isEditing else { return }
                        // Tapping the current rating clears it.
                        stay.rating = (stay.rating == star) ? nil : star
                    }
            }

            if isEditing {
                Spacer()
                Text("Tap to rate")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
    }

    private func deleteStay() {
        // Pop before deleting so the view never renders a deleted model.
        dismiss()
        modelContext.delete(stay)
    }

    private func openInMaps() {
        let mapItem = MKMapItem(
            location: CLLocation(latitude: stay.latitude, longitude: stay.longitude),
            address: nil)
        mapItem.name = stay.name
        mapItem.openInMaps()
    }

    private func callHotel(_ phone: String) {
        let cleaned = phone.replacingOccurrences(of: "[^0-9+]", with: "", options: .regularExpression)
        if let url = URL(string: "tel://\(cleaned)") {
            UIApplication.shared.open(url)
        }
    }
}
