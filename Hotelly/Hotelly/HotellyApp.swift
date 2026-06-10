import SwiftUI
import SwiftData

@main
struct HotellyApp: App {
    var sharedModelContainer: ModelContainer = {
        do {
            return try ModelContainer(for: HotelStay.self)
        } catch {
            // Development posture per spec: fail loudly, never silently
            // delete the user's store.
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            // Temporary root — replaced by HomeMapView in Task 8.
            VStack(spacing: 12) {
                Image(systemName: "building.2.fill")
                    .font(.system(size: 60))
                    .foregroundColor(.accentColor)
                Text("Hotelly")
                    .font(.largeTitle)
                    .bold()
            }
        }
        .modelContainer(sharedModelContainer)
    }
}
