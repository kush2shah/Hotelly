import SwiftUI
import SwiftData
import MapKit

/// Root screen: full-screen map of every stay, with the timeline in a
/// persistent bottom sheet (Flighty-style).
struct HomeMapView: View {
    @Query private var stays: [HotelStay]
    @State private var selectedStay: HotelStay?
    @State private var showPassport = false
    @State private var showSettings = false
    @State private var cameraPosition: MapCameraPosition = .automatic
    @State private var sheetDetent: PresentationDetent = .medium
    // Always true in practice; a real binding lets onDismiss re-present the
    // sheet if UIKit ever dismisses it (nested-sheet churn, scene changes).
    @State private var showTimeline = true

    var body: some View {
        Map(position: $cameraPosition) {
            ForEach(stays) { stay in
                Annotation(stay.name, coordinate: stay.coordinate) {
                    Button {
                        // A detail-screen delete removes the model shortly
                        // after the pop; the pin can outlive it by a render.
                        guard !stay.isDeleted else { return }
                        selectedStay = stay
                    } label: {
                        StayPin(stay: stay)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .mapStyle(.standard(elevation: .realistic))
        .overlay(alignment: .topTrailing) {
            VStack(spacing: 12) {
                mapButton(icon: "person.text.rectangle", label: "Passport") {
                    showPassport = true
                }
                mapButton(icon: "gearshape", label: "Settings") {
                    showSettings = true
                }
            }
            .padding(.trailing)
        }
        .sheet(isPresented: $showTimeline, onDismiss: { showTimeline = true }) {
            StaysTimelineView(
                selectedStay: $selectedStay,
                showPassport: $showPassport,
                showSettings: $showSettings
            )
            .presentationDetents([.height(96), .medium, .large], selection: $sheetDetent)
            .presentationBackgroundInteraction(.enabled(upThrough: .medium))
            .interactiveDismissDisabled()
        }
        .onChange(of: selectedStay) { _, stay in
            guard let stay else { return }
            // At the collapsed detent the pushed detail would be invisible;
            // raise to medium (but never pull a large sheet down).
            if sheetDetent == .height(96) {
                sheetDetent = .medium
            }
            flyTo(stay.coordinate)
        }
        .onChange(of: stays.count) { oldCount, newCount in
            guard newCount > oldCount,
                  let newest = stays.max(by: { $0.createdAt < $1.createdAt }) else { return }
            flyTo(newest.coordinate)
        }
    }

    private func flyTo(_ coordinate: CLLocationCoordinate2D) {
        withAnimation(.easeInOut(duration: 0.8)) {
            cameraPosition = .region(MKCoordinateRegion(
                center: coordinate,
                span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)
            ))
        }
    }

    private func mapButton(icon: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.title3)
                .frame(width: 44, height: 44)
                .background(.thinMaterial, in: Circle())
        }
        .accessibilityLabel(label)
    }
}

// MARK: - Map Pin

struct StayPin: View {
    let stay: HotelStay

    private var brand: HotelBrand? {
        stay.brandId.flatMap { BrandManager.shared.findBrand(byId: $0)?.brand }
    }

    var body: some View {
        ZStack {
            Circle()
                .fill(brand?.colorPalette.primaryColor() ?? Color.accentColor)
            Image(systemName: "bed.double.fill")
                .font(.system(size: 11))
                .foregroundColor(
                    brand?.colorPalette.primaryPrefersDarkText == true ? .black : .white)
        }
        .frame(width: 28, height: 28)
        .overlay(Circle().stroke(.white, lineWidth: 2))
        .shadow(radius: 2)
    }
}

#Preview {
    HomeMapView()
        .modelContainer(for: HotelStay.self, inMemory: true)
}
