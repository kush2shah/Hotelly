# Hotel Brand Research Guide

## Purpose

This guide provides step-by-step instructions for researching hotel brands, compiling brand data, sourcing logos, and extracting color palettes for the Hotel Logger app.

---

## Step 1: Identify Brands in a Portfolio

### For Major Portfolios (Marriott, Hilton, Hyatt, IHG, Accor)

1. **Visit the official website**
   - Navigate to the "Our Brands" or "Portfolio" section
   - Example: https://www.marriott.com/marriott-brands.mi

2. **Document each brand**
   - Full official name
   - Brand positioning/tier (luxury, upscale, midscale, etc.)
   - Launch year (if notable)
   - Number of properties (optional, for prioritization)

3. **Common locations for brand lists:**
   - Parent company investor relations page
   - Loyalty program website
   - Wikipedia (verify with official sources)
   - Franchise development pages

### Example: Marriott Bonvoy

**Official source:** https://www.marriott.com/loyalty/brands.mi

**Brands by tier:**
- **Luxury:** Ritz-Carlton, St. Regis, JW Marriott, W Hotels, Luxury Collection, EDITION, Ritz-Carlton Reserve
- **Premium:** Marriott Hotels, Sheraton, Westin, Renaissance, Le Méridien, Delta Hotels, Gaylord, Autograph Collection, Tribute Portfolio, Design Hotels
- **Select:** Courtyard, Four Points, SpringHill Suites, Protea, Aloft, AC Hotels, Moxy
- **Longer Stays:** Residence Inn, TownePlace Suites, Element, Homes & Villas

---

## Step 2: Source Brand Logos

### Priority Order (Use First Available)

#### Option A: Official Brand Guidelines (Preferred)

**Where to look:**
1. Google search: `[Brand Name] brand guidelines PDF`
2. Parent company franchisee portal (sometimes public)
3. Press/media kit: `[Brand].com/press` or `/media`
4. Example: Marriott Brand Standards (for franchisees)

**What to download:**
- Vector logos (SVG, AI, EPS)
- High-resolution PNG (if vector unavailable)
- Both horizontal and vertical layouts (if available)
- Monochrome version (for small displays)

**Terms of use:**
- Most brand guidelines allow informational use
- Screenshot or save the "usage guidelines" section
- Note any restrictions

#### Option B: Press Kits

**Check these pages:**
- `[CompanyName].com/news`
- `[CompanyName].com/media`
- `[CompanyName].com/press`
- LinkedIn company page (sometimes has logo)

**Example URLs:**
- Hilton: https://newsroom.hilton.com/
- Hyatt: https://newsroom.hyatt.com/
- IHG: https://www.ihgplc.com/en/news-and-media

#### Option C: Logo Databases

**Recommended sites:**
1. **Brandfetch** (https://brandfetch.com)
   - Search for hotel brand
   - Download SVG/PNG
   - Check license (usually free for non-commercial)

2. **SeekLogo** (https://seeklogo.com)
   - Large database of vector logos
   - Quality varies - inspect before using
   - Public domain/CC licenses

3. **Brands of the World** (https://www.brandsoftheworld.com)
   - High-quality vector logos
   - Community uploads (verify accuracy)

4. **Wikipedia/Wikimedia Commons**
   - Some hotel logos available
   - Check license (usually public domain or CC)

#### Option D: Vector Recreation

**When to use:**
- Logo not publicly available
- Only low-res raster available
- Existing logo quality poor

**How to recreate:**
1. Find highest-quality image of logo (hotel website, signage photos)
2. Use vector graphics tool:
   - **Adobe Illustrator** (paid): Image Trace feature
   - **Figma** (free): Manual tracing with pen tool
   - **Inkscape** (free): Bitmap tracing
3. Match colors to brand colors (see Step 3)
4. Export as SVG

**Outsourcing option:**
- Hire designer on Fiverr/Upwork ($5-20 per logo)
- Provide reference images
- Request SVG + PNG output

### Logo File Requirements

**SVG (Vector):**
- Clean paths (no unnecessary points)
- No embedded raster images
- Optimized/compressed (use SVGO tool)
- Max file size: 50KB

**PNG (Fallback):**
- Minimum 300x300px (prefer 600x600px)
- Transparent background
- @3x resolution for iOS Retina
- Compressed (use ImageOptim or TinyPNG)
- Max file size: 200KB

---

## Step 3: Extract Brand Colors

### Method A: Official Brand Guidelines (Most Accurate)

**Look for:**
- "Color palette" or "Brand colors" section
- Usually provides hex codes (e.g., `#003B5C`)
- Primary, secondary, and accent colors
- Sometimes includes CMYK/RGB values

**Example from Ritz-Carlton guidelines:**
- Primary: Navy Blue (`#003B5C`)
- Secondary: Gold (`#C8A882`)
- Accent: White (`#FFFFFF`)

**Where to find:**
- Brand standards PDF (page 10-20 typically)
- Franchisee portal
- Design system documentation

### Method B: Extract from Logo (Automated)

**Tools:**

1. **ColorThief (Python/JavaScript)**
   ```python
   from colorthief import ColorThief

   ct = ColorThief('marriott_logo.png')
   dominant_color = ct.get_color(quality=1)
   palette = ct.get_palette(color_count=3)

   print(f"Primary: #{dominant_color[0]:02x}{dominant_color[1]:02x}{dominant_color[2]:02x}")
   ```

2. **Adobe Color** (https://color.adobe.com)
   - Upload logo image
   - Click "Extract theme"
   - Get 5-color palette
   - Manually select 3 best colors

3. **Coolors.co** (https://coolors.co/image-picker)
   - Upload logo
   - Click on colors to extract hex codes
   - Generate palette variations

4. **ImageColorPicker.com**
   - Online tool
   - Upload image
   - Click on logo to sample colors

### Method C: Manual Sampling

1. Open logo in image editor (Preview, Photoshop, Figma)
2. Use eyedropper/color picker tool
3. Sample 3-5 prominent colors
4. Note hex values

### Color Selection Guidelines

**Choose 3 colors:**

1. **Primary** - Main brand color (usually logo dominant color)
   - Most prominent in logo
   - Used for brand recognition
   - Example: Starbucks green, Marriott red

2. **Secondary** - Complementary/accent color
   - Second most prominent in logo
   - Often used for backgrounds or highlights
   - Example: Gold in Ritz-Carlton, Brown in Hyatt

3. **Accent** - Contrast color
   - Used for text, borders, highlights
   - Often white, black, or high-contrast color
   - Ensures readability in UI

**Color Testing:**
- Test colors in app UI mockup
- Ensure sufficient contrast (WCAG 2.1 AA standard)
  - Use https://webaim.org/resources/contrastchecker/
  - Primary vs white: 4.5:1 ratio minimum
- Colors should be distinguishable from other brands

---

## Step 4: Compile Brand Metadata

### Required Fields

```json
{
  "id": "brand-slug",                    // Lowercase, hyphenated
  "name": "Official Brand Name",         // As branded (caps, spacing)
  "tier": "luxury|upper-upscale|...",   // See tier guide below
  "logoAsset": "portfolio_brand_logo.svg",
  "colorPalette": {
    "primary": "#HEXCODE",
    "secondary": "#HEXCODE",
    "accent": "#HEXCODE"
  },
  "searchAliases": []                    // Common variations
}
```

### Tier Classification

Use STR (Smith Travel Research) standards:

| Tier | Description | Price Range | Examples |
|------|-------------|-------------|----------|
| **luxury** | 5-star, luxury amenities, prime locations | $400+ | Ritz-Carlton, Park Hyatt, St. Regis |
| **upper-upscale** | Full-service, upscale | $200-400 | Marriott, Hilton, Grand Hyatt |
| **upscale** | Limited full-service or select-service | $150-250 | Courtyard, Hilton Garden Inn |
| **upper-midscale** | Limited service, free breakfast | $100-150 | Holiday Inn Express, Hampton |
| **midscale** | Basic full-service | $80-120 | Holiday Inn, Comfort Inn |
| **economy** | Budget, minimal amenities | $50-80 | Days Inn, Super 8 |

**How to determine:**
- Check brand's official positioning
- Look at average nightly rates on booking sites
- Compare to known brands in each tier
- Parent company's brand architecture

### Search Aliases

**Include:**
- Abbreviations: "JW" for "JW Marriott", "AC" for "AC Hotels"
- Without spaces: "jwmarriott", "holidayinn"
- With punctuation: "St. Regis" vs "St Regis"
- Common misspellings: "Waldorf" vs "Waldorf-Astoria"
- Informal names: "W" for "W Hotels"

**Example:**
```json
"searchAliases": [
  "jw",
  "jw marriott",
  "jwmarriott",
  "j w marriott",
  "j.w. marriott"
]
```

---

## Step 5: Quality Assurance

### Logo Checklist
- [ ] SVG is clean vector (no embedded images)
- [ ] PNG has transparent background
- [ ] Logo is legible at 50x50px
- [ ] File size under limits (50KB SVG, 200KB PNG)
- [ ] Colors match brand guidelines (if available)
- [ ] Named according to convention

### Color Checklist
- [ ] Hex codes are valid 6-digit format
- [ ] Colors tested in UI (sufficient contrast)
- [ ] Primary color is recognizable brand color
- [ ] Accent color is distinct from primary/secondary
- [ ] Colors match official guidelines (if available)

### Data Checklist
- [ ] Brand ID is unique and lowercase-hyphenated
- [ ] Brand name matches official branding (caps, spacing)
- [ ] Tier is appropriate based on STR standards
- [ ] Search aliases cover common variations
- [ ] All required fields present and valid JSON

---

## Step 6: Testing Brand Matching

### Create Test Cases

**For each brand, test these scenarios:**

1. **Exact match**: "The Ritz-Carlton, Half Moon Bay"
2. **Abbreviated**: "Ritz Carlton Half Moon Bay" (no "The")
3. **With location first**: "Half Moon Bay Ritz-Carlton"
4. **Alias match**: "Ritz Half Moon Bay"
5. **Generic name**: "Marriott San Francisco" (ambiguous - which Marriott?)

### Test in App

```swift
let manager = BrandManager.shared
let testCases = [
    "The Ritz-Carlton, Half Moon Bay",
    "Courtyard by Marriott San Francisco Downtown",
    "Park Hyatt New York"
]

for testCase in testCases {
    if let result = manager.matchBrand(hotelName: testCase) {
        print("✅ \(testCase)")
        print("   Brand: \(result.brand.name)")
        print("   Confidence: \(result.confidence * 100)%")
    } else {
        print("❌ \(testCase) - No match")
    }
}
```

### Success Criteria
- **Exact name**: >90% confidence
- **Abbreviated**: >80% confidence
- **Alias**: >70% confidence
- **Generic**: <50% confidence (correctly rejects ambiguous)

---

## Research Workflow (Recommended)

### For Each Portfolio:

**Week 1: Data Collection**
- [ ] Identify all brands in portfolio (official website)
- [ ] Create spreadsheet with brand names and tiers
- [ ] Prioritize top 10 brands by property count

**Week 2: Logo Sourcing**
- [ ] Download logos for top 10 brands
- [ ] Check brand guidelines for official colors
- [ ] Convert to required formats (SVG + PNG)

**Week 3: Color Extraction & Metadata**
- [ ] Extract/document color palettes
- [ ] Generate search aliases
- [ ] Add brands to `brands.json`

**Week 4: Testing & QA**
- [ ] Test brand matching with real hotel names
- [ ] Validate logo display in app
- [ ] Review color contrast in UI

---

## Tools & Resources

### Design Tools
- **Figma** (free): Logo editing, color extraction
- **Adobe Illustrator** (paid): Vector logo creation
- **Inkscape** (free): Open-source vector editor
- **ImageOptim** (free): Image compression (Mac)
- **SVGO** (free): SVG optimization CLI tool

### Color Tools
- **Adobe Color**: color.adobe.com
- **Coolors**: coolors.co
- **WebAIM Contrast Checker**: webaim.org/resources/contrastchecker/
- **ColorThief**: lokeshdhakar.com/projects/color-thief/

### Research Resources
- **Wikipedia**: List of hotel chains
- **Hotel News Resource**: hotelnewsresource.com
- **STR (Smith Travel Research)**: str.com (paid, but has free reports)
- **Parent company investor relations pages**

### Automation
- **Python script** for batch color extraction (see `/scripts` folder)
- **JSON validator** to check brands.json syntax
- **Fuzzy matching tester** (BrandManager.swift)

---

## FAQ

**Q: What if I can't find a logo for a brand?**
A: Use a placeholder generic hotel icon, or hire a designer to recreate it from photos. Mark it in a TODO list for future improvement.

**Q: Can I use logos from Google Images?**
A: Only if you can trace them to an official source with usage rights. Prefer brand guidelines, press kits, or free logo databases.

**Q: How do I handle sub-brands? (e.g., "Autograph Collection by Marriott")**
A: Treat as separate brand entry. Include parent brand in search aliases.

**Q: What if a brand has multiple logos (old vs. new)?**
A: Use the current official logo. Note the change date in research notes if recent.

**Q: How often should I update brand data?**
A: Quarterly for new brands/mergers. Annually for logo/color refreshes.

---

## Next Steps

After completing research for a portfolio:
1. Update `brands.json` with new brands
2. Add logo files to `Resources/Logos/`
3. Test brand matching with 10 sample hotels
4. Create PR with research notes and sources
5. Update `BRAND_ASSETS_README.md` with count

---

**Document Version:** 1.0
**Last Updated:** 2025-12-30
**Author:** Kush
