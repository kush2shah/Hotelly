# Brand Assets Guide

## Directory Structure

```
Hotelly/Hotelly/
├── Resources/
│   ├── BrandData/
│   │   └── brands.json          # Brand taxonomy database
│   └── Logos/
│       ├── SVG/                 # Vector logos (preferred)
│       └── PNG/                 # Raster fallbacks (300x300px min)
└── Models/
    ├── HotelBrand.swift         # Brand model
    ├── BrandPortfolio.swift     # Portfolio model
    └── BrandManager.swift       # Brand data manager
```

## Logo Naming Convention

```
{portfolio-slug}_{brand-slug}_logo.{svg|png}
```

### Examples:
- `marriott-bonvoy_ritz-carlton_logo.svg`
- `hilton-honors_waldorf-astoria_logo.svg`
- `world-of-hyatt_park-hyatt_logo.svg`
- `independent_hotel_logo.svg`

## Logo Requirements

### SVG (Preferred)
- Vector format for scalability
- Clean, optimized paths
- No embedded images
- Monochrome or brand colors

### PNG (Fallback)
- Minimum 300x300px
- Transparent background
- @3x resolution for Retina displays
- Compressed with ImageOptim or similar

## Adding New Brands

### 1. Add Brand to JSON

Edit `Hotelly/Hotelly/Resources/BrandData/brands.json`:

```json
{
  "id": "brand-slug",
  "name": "Brand Display Name",
  "tier": "luxury|upper-upscale|upscale|upper-midscale|midscale|economy",
  "logoAsset": "portfolio-slug_brand-slug_logo.svg",
  "colorPalette": {
    "primary": "#HEXCODE",
    "secondary": "#HEXCODE",
    "accent": "#HEXCODE"
  },
  "searchAliases": [
    "common abbreviations",
    "alternate spellings"
  ]
}
```

### 2. Add Logo Files

Place logo files in appropriate directory:
- SVG: `Hotelly/Hotelly/Resources/Logos/SVG/`
- PNG: `Hotelly/Hotelly/Resources/Logos/PNG/`

### 3. Update Xcode Project

Add logo files to Xcode target:
1. Right-click `Resources/Logos` folder in Xcode
2. Select "Add Files to Hotelly..."
3. Ensure "Copy items if needed" is checked
4. Ensure target membership includes "Hotelly"

### 4. Update Metadata

Increment counts in `brands.json` metadata:

```json
"metadata": {
  "version": "0.2.0",
  "lastUpdated": "2025-12-30",
  "totalPortfolios": 4,
  "totalBrands": 11  // Increment this
}
```

## Color Palette Guidelines

### Extraction Methods

1. **Official Brand Guidelines** (preferred)
   - Check brand's press/media kit
   - Look for franchisee brand standards PDFs
   - Use documented hex codes

2. **Logo Extraction**
   - Use ColorThief or similar tool
   - Extract 3 most prominent colors
   - Validate sufficient contrast (WCAG 2.1 AA)

3. **Manual Selection**
   - Use Adobe Color or Coolors.co
   - Sample directly from brand website
   - Test in app UI for legibility

### Color Roles

- **Primary**: Main brand color (logo dominant color)
- **Secondary**: Accent or complementary color
- **Accent**: Contrast color for text/borders (often white/black)

## Brand Tier Classification

Based on STR (Smith Travel Research) standards:

| Tier | Characteristics | Examples |
|------|----------------|----------|
| **Luxury** | Full-service, premium amenities, upscale locations | Ritz-Carlton, Park Hyatt, Waldorf Astoria |
| **Upper Upscale** | Full-service, business-oriented | Marriott, Hilton, Grand Hyatt |
| **Upscale** | Limited full-service or select-service | Courtyard, Hilton Garden Inn, Hyatt Place |
| **Upper Midscale** | Limited service, breakfast included | Holiday Inn Express, Hampton, Fairfield |
| **Midscale** | Basic full-service or enhanced limited-service | Holiday Inn, Comfort Inn, Quality Inn |
| **Economy** | Limited amenities, budget-focused | Days Inn, Super 8, Motel 6 |

## Search Aliases

Include common variations users might search:

```json
"searchAliases": [
  "jw",                    // Abbreviation
  "jw marriott",           // Full name with spaces
  "jwmarriott",           // No spaces
  "j w marriott",         // Extra spaces
  "j.w. marriott"         // Punctuation variations
]
```

### Best Practices:
- Include abbreviations (W, JW, AC)
- Include with/without spaces
- Include with/without punctuation
- Include common misspellings (optional)
- Lowercase only (matching is case-insensitive)

## Logo Sourcing

### Official Sources (Preferred)
1. Brand's press/media kit
2. Franchisee brand standards portal
3. Parent company investor relations
4. LinkedIn company pages

### Secondary Sources
1. Brandfetch.com API
2. SeekLogo.com
3. Brands of the World
4. Wikipedia (verify license)

### Legal Compliance
- Only use logos for informational purposes
- Include disclaimer in app settings
- Do not imply endorsement
- Do not use in marketing materials
- Reference: Nominative fair use doctrine

## Testing Brand Matching

Use `BrandManager.matchBrand(hotelName:)` to test:

```swift
let manager = BrandManager.shared
let result = manager.matchBrand(hotelName: "The Ritz-Carlton, Half Moon Bay")

if let match = result {
    print("Brand: \(match.brand.name)")
    print("Portfolio: \(match.portfolio.name)")
    print("Confidence: \(match.confidence * 100)%")
}
```

### Confidence Scoring
- **>90%**: Excellent match (exact name or primary alias)
- **70-90%**: Good match (partial name or secondary alias)
- **50-70%**: Fair match (weak signal, ask user to confirm)
- **<50%**: No match (show "Independent" or manual entry)

## Maintenance

### Quarterly Tasks
- [ ] Review hotel industry M&A announcements
- [ ] Update rebranded properties
- [ ] Add new brand launches
- [ ] Remove defunct brands

### Annual Tasks
- [ ] Refresh brand color palettes (companies rebrand)
- [ ] Update tier classifications
- [ ] Audit logo quality
- [ ] Review search aliases based on user data

## Contributing

See `Documentation/Research/BRAND_RESEARCH_GUIDE.md` for research methodology.

For logo submissions, create a pull request with:
1. Updated `brands.json`
2. Logo files (SVG + PNG)
3. Documentation of source/license

---

**Last Updated:** 2025-12-30
**Maintained By:** Kush
