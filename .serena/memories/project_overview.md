# Hotelly - Project Overview

## Purpose
Hotelly is an iOS app for tracking hotel stays. Users can search for hotels, match them to known hotel brands (Marriott, Hilton, Hyatt, etc.), and log their stays.

## Tech Stack
- **Language**: Swift
- **UI Framework**: SwiftUI
- **Data Persistence**: SwiftData
- **Mapping**: MapKit (MKLocalSearch for hotel search)
- **Minimum iOS**: iOS 17+ (uses SwiftData, modern SwiftUI)

## Project Structure
```
Hotelly/
├── HotellyApp.swift          # App entry point, ModelContainer setup
├── ContentView.swift         # Main dashboard view
├── Item.swift                # Default SwiftData model (placeholder)
├── Models/
│   ├── BrandManager.swift    # Singleton for brand matching logic
│   ├── BrandPortfolio.swift  # Portfolio model (Marriott, Hilton, etc.)
│   └── HotelBrand.swift      # Individual brand model (Ritz-Carlton, etc.)
├── Services/
│   └── HotelSearchService.swift  # MapKit-based hotel search
├── Views/
│   └── HotelSearchView.swift     # Search UI with results list
└── Resources/
    └── BrandData/
        └── brands.json       # JSON database of hotel brands/portfolios
```

## Key Components
- **BrandManager**: Singleton that loads brands.json and provides fuzzy matching
- **HotelSearchService**: Uses MKLocalSearch to find hotels, then matches to brands
- **HotelSearchResult**: Combines MapKit result with brand match info
