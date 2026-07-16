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
    /// Collapsed height of the persistent timeline sheet. The map's bottom
    /// safe-area inset must match it so Apple's attribution/legal link stays
    /// visible above the sheet.
    private static let collapsedSheetHeight: CGFloat = 96

    @State private var cameraPosition: MapCameraPosition = .automatic
    @State private var sheetDetent: PresentationDetent = .height(collapsedSheetHeight)
    // Always true in practice; a real binding lets onDismiss re-present the
    // sheet if UIKit ever dismisses it (nested-sheet churn, scene changes).
    @State private var showTimeline = true
    @Namespace private var mapScope

    var body: some View {
        // The sheet's .height detent is measured from the screen edge, but
        // safeAreaInset stacks on top of the device's own bottom inset (home
        // indicator) — subtract it so the attribution sits just above the
        // sheet rather than floating ~34pt over it.
        GeometryReader { geo in
            mapStack(bottomInset: max(0, Self.collapsedSheetHeight - geo.safeAreaInsets.bottom))
        }
    }

    private func mapStack(bottomInset: CGFloat) -> some View {
        Map(position: $cameraPosition, scope: mapScope) {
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
        // Empty control set: the only compass is the scoped one we place
        // ourselves below the buttons (the default one renders under them).
        .mapControls {}
        // The persistent sheet covers the map's bottom edge; insetting the
        // safe area keeps Apple's attribution/legal link visible above it.
        .safeAreaInset(edge: .bottom) {
            Color.clear.frame(height: bottomInset)
        }
        .overlay(alignment: .topTrailing) {
            VStack(spacing: 12) {
                mapButton(icon: "person.text.rectangle", label: "Passport") {
                    showPassport = true
                }
                mapButton(icon: "gearshape", label: "Settings") {
                    showSettings = true
                }
                // Owning compass placement (via the map scope) keeps it from
                // appearing under these buttons at the default position.
                MapCompass(scope: mapScope)
            }
            .padding(.trailing)
        }
        .mapScope(mapScope)
        .sheet(isPresented: $showTimeline, onDismiss: { showTimeline = true }) {
            StaysTimelineView(
                selectedStay: $selectedStay,
                showPassport: $showPassport,
                showSettings: $showSettings,
                sheetDetent: $sheetDetent
            )
            .presentationDetents(
                [.height(Self.collapsedSheetHeight), .medium, .large],
                selection: $sheetDetent
            )
            .presentationBackgroundInteraction(.enabled(upThrough: .medium))
            .interactiveDismissDisabled()
        }
        .onChange(of: selectedStay) { _, stay in
            guard let stay else { return }
            // At the collapsed detent the pushed detail would be invisible;
            // raise to medium (but never pull a large sheet down).
            if sheetDetent == .height(Self.collapsedSheetHeight) {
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
