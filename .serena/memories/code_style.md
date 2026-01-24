# Hotelly - Code Style & Conventions

## Swift Style
- Modern Swift 5.9+ syntax
- SwiftUI declarative views
- `@MainActor` for thread safety on observable classes
- MARK comments to organize view sections (e.g., `// MARK: - Search Bar`)

## Naming Conventions
- Types: PascalCase (e.g., `HotelSearchResult`, `BrandManager`)
- Properties/Methods: camelCase (e.g., `searchResults`, `matchBrand(hotelName:)`)
- File names match primary type name

## Patterns Used
- **Singleton**: `BrandManager.shared`
- **ObservableObject**: For state management (`@Published` properties)
- **Codable**: For JSON serialization of brand data

## SwiftUI Conventions
- `@StateObject` for owned observable objects
- `@State` for local view state
- `@Environment` for system-provided values (dismiss, modelContext)
- Extract computed properties for sub-views (e.g., `private var searchBar: some View`)

## Documentation
- `///` doc comments for public methods
- Inline comments for non-obvious logic
