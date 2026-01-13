# Xcode Integration Quick Start

## Adding Files to Xcode Project

### Step 1: Open Project
```bash
cd /Users/kush/Developer/Hotelly/Hotelly
open Hotelly.xcodeproj
```

### Step 2: Add Model Files

1. In Xcode, right-click on the `Hotelly` folder (blue icon)
2. Select **New Group** → Name it `Models`
3. Right-click `Models` → **Add Files to "Hotelly"...**
4. Navigate to: `Hotelly/Hotelly/Models/`
5. Select all 3 files:
   - `HotelBrand.swift`
   - `BrandPortfolio.swift`
   - `BrandManager.swift`
6. Options:
   - ✅ **Copy items if needed**
   - ✅ **Create groups**
   - ✅ Target: **Hotelly**
7. Click **Add**

### Step 3: Add Service Files

1. Right-click `Hotelly` folder → **New Group** → Name it `Services`
2. Right-click `Services` → **Add Files to "Hotelly"...**
3. Select: `Hotelly/Hotelly/Services/HotelSearchService.swift`
4. Same options as above → **Add**

### Step 4: Add View Files

1. Right-click `Hotelly` folder → **New Group** → Name it `Views`
2. Right-click `Views` → **Add Files to "Hotelly"...**
3. Select: `Hotelly/Hotelly/Views/HotelSearchView.swift`
4. Same options as above → **Add**

### Step 5: Add Resources

1. Right-click `Hotelly` folder → **New Group** → Name it `Resources`
2. Right-click `Resources` → **Add Files to "Hotelly"...**
3. Navigate to: `Hotelly/Hotelly/Resources/`
4. Select the **entire Resources folder**
5. Options:
   - ✅ **Copy items if needed**
   - ✅ **Create folder references** (important for subdirectories)
   - ✅ Target: **Hotelly**
6. Click **Add**

### Step 6: Verify Structure

Your Xcode navigator should look like:

```
Hotelly (project)
└── Hotelly (app)
    ├── HotellyApp.swift
    ├── ContentView.swift
    ├── Item.swift
    ├── Models/
    │   ├── HotelBrand.swift
    │   ├── BrandPortfolio.swift
    │   └── BrandManager.swift
    ├── Services/
    │   └── HotelSearchService.swift
    ├── Views/
    │   └── HotelSearchView.swift
    ├── Resources/
    │   ├── BrandData/
    │   │   └── brands.json
    │   └── Logos/
    │       ├── SVG/
    │       └── PNG/
    └── Assets.xcassets/
```

## Step 7: Build & Test

### Build the Project

```bash
# From terminal
cd Hotelly
xcodebuild -scheme Hotelly -sdk iphonesimulator -destination 'platform=iOS Simulator,name=iPhone 15'
```

Or in Xcode:
- **Cmd + B** to build

### Run in Simulator

1. Select iPhone simulator (top left)
2. **Cmd + R** to run
3. Should build without errors

### Test Search View

**Option A: Preview (Quick Test)**

Add to `ContentView.swift`:

```swift
import SwiftUI

struct ContentView: View {
    var body: some View {
        HotelSearchView()
    }
}

#Preview {
    ContentView()
}
```

**Option B: Present from Button**

```swift
import SwiftUI

struct ContentView: View {
    @State private var showSearch = false

    var body: some View {
        NavigationView {
            VStack {
                Button("Search Hotels") {
                    showSearch = true
                }
            }
            .sheet(isPresented: $showSearch) {
                HotelSearchView()
            }
        }
    }
}
```

## Common Build Issues

### Issue: "Cannot find 'BrandManager' in scope"

**Solution:** Make sure BrandManager.swift is added to Hotelly target
1. Select `BrandManager.swift` in navigator
2. Check **Target Membership** in right panel
3. Ensure **Hotelly** is checked

### Issue: "brands.json not found"

**Solution:** Verify Resources folder added as folder reference
1. Select Resources folder in navigator
2. Right panel → **Identity and Type**
3. Should show "Type: Folder Reference" (blue folder icon)
4. If not: Delete Resources, re-add using "Create folder references"

### Issue: "Missing MapKit framework"

**Solution:** MapKit should be auto-linked, but if not:
1. Select project (top of navigator)
2. Select **Hotelly** target
3. **General** tab → **Frameworks, Libraries, and Embedded Content**
4. Click **+** → Search "MapKit" → Add

## Testing Brand Matching

### In Xcode Playground

Create a new playground to test:

```swift
import Foundation

// Copy BrandManager, HotelBrand, BrandPortfolio code here
// Or import if in same module

let manager = BrandManager.shared

// Wait for JSON to load
DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
    // Test brand matching
    let testNames = [
        "The Ritz-Carlton, Half Moon Bay",
        "JW Marriott San Francisco",
        "Park Hyatt New York"
    ]

    for name in testNames {
        if let result = manager.matchBrand(hotelName: name) {
            print("✅ \(name)")
            print("   Brand: \(result.brand.name)")
            print("   Portfolio: \(result.portfolio.name)")
            print("   Confidence: \(Int(result.confidence * 100))%\n")
        } else {
            print("❌ \(name) - No match\n")
        }
    }
}
```

### In App (Live Search)

1. Run app in simulator
2. Tap search button
3. Type "ritz carlton"
4. Should see MapKit results with brand matches
5. Check confidence indicators

## Next Steps After Integration

1. ✅ Verify all files compile
2. ✅ Test HotelSearchView in simulator
3. ✅ Search for a real hotel, verify brand matching
4. 🚧 Populate brands.json with more brands (see Documentation/Research/BRAND_RESEARCH_GUIDE.md)
5. 🚧 Add logo files to Resources/Logos/
6. 🚧 Replace placeholder logo display with actual SVG loading

## Useful Commands

```bash
# Build from terminal
xcodebuild -scheme Hotelly -sdk iphonesimulator

# Clean build folder
xcodebuild clean -scheme Hotelly

# Run tests
xcodebuild test -scheme Hotelly -destination 'platform=iOS Simulator,name=iPhone 15'

# List available simulators
xcrun simctl list devices

# Open simulator
open -a Simulator
```

## File Locations Reference

```
/Users/kush/Developer/Hotelly/
├── Hotelly/Hotelly/
│   ├── Models/              # Add to Xcode
│   ├── Services/            # Add to Xcode
│   ├── Views/               # Add to Xcode
│   └── Resources/           # Add to Xcode (folder reference)
└── Documentation/           # Reference only (not in Xcode)
    ├── BRAND_ASSETS_README.md
    ├── IMPLEMENTATION_SUMMARY.md
    └── Research/
        ├── API_INTEGRATION_RESEARCH.md
        ├── BRAND_RESEARCH_GUIDE.md
        └── LOGO_LEGAL_COMPLIANCE.md
```

---

**Quick Start Checklist:**

- [ ] Open Hotelly.xcodeproj in Xcode
- [ ] Add Models folder (3 files)
- [ ] Add Services folder (1 file)
- [ ] Add Views folder (1 file)
- [ ] Add Resources folder (as folder reference)
- [ ] Build project (Cmd+B)
- [ ] Run in simulator (Cmd+R)
- [ ] Test search view with "ritz carlton"
- [ ] Verify brand matching works

**Estimated time:** 10-15 minutes

If issues, see **Common Build Issues** section above.
