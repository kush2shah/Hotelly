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
            HomeMapView()
        }
        .modelContainer(sharedModelContainer)
    }
}
