//
//  HotellyApp.swift
//  Hotelly
//
//  Created by Kush Shah on 12/30/25.
//

import SwiftUI
import SwiftData

@main
struct HotellyApp: App {
    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            HotelStay.self,
        ])
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            // Migration failed - delete the old store and create a fresh one
            // This is acceptable during development when schema changes frequently
            print("Migration failed, recreating database: \(error)")

            // Delete the old store
            let url = URL.applicationSupportDirectory.appending(path: "default.store")
            try? FileManager.default.removeItem(at: url)

            // Also remove related files
            let walUrl = URL.applicationSupportDirectory.appending(path: "default.store-wal")
            let shmUrl = URL.applicationSupportDirectory.appending(path: "default.store-shm")
            try? FileManager.default.removeItem(at: walUrl)
            try? FileManager.default.removeItem(at: shmUrl)

            // Try again with fresh store
            do {
                return try ModelContainer(for: schema, configurations: [modelConfiguration])
            } catch {
                fatalError("Could not create ModelContainer after reset: \(error)")
            }
        }
    }()

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(sharedModelContainer)
    }
}
