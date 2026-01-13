# Hotel Search API Integration Research

## Overview

This document evaluates different APIs for hotel search and brand identification in the Hotel Logger app. The primary requirement is to help users find hotels by name/location and automatically identify the hotel's brand affiliation.

## Requirements

1. **Search by name or location** (e.g., "Ritz Carlton Half Moon Bay")
2. **Get hotel details**: Address, coordinates, phone
3. **Identify brand** (ideally from API, or via fuzzy matching)
4. **Free or low-cost** for indie app usage
5. **iOS Swift integration**
6. **Good international coverage**

---

## Option 1: MapKit Local Search (Apple Maps)

### Capabilities
- iOS native framework (`MKLocalSearch`)
- Search for hotels by name, category, or location
- Returns `MKMapItem` with:
  - Name
  - Address
  - Coordinates
  - Phone number
  - URL
  - PlacemarkType (hotel category)

### Brand Identification
- **No explicit brand field**
- Hotel name is returned as-is from Apple Maps data
- Examples:
  - "The Ritz-Carlton, Half Moon Bay"
  - "Courtyard by Marriott San Francisco"
  - "Holiday Inn Express & Suites"
- **Requires fuzzy matching** against our brand taxonomy

### Pricing
- **FREE** for iOS apps
- No API keys or authentication required
- No rate limits for reasonable usage

### iOS Integration
```swift
import MapKit

func searchHotel(query: String) {
    let request = MKLocalSearch.Request()
    request.naturalLanguageQuery = query
    request.resultTypes = .pointOfInterest

    let search = MKLocalSearch(request: request)
    search.start { response, error in
        guard let response = response else { return }

        for item in response.mapItems {
            if item.pointOfInterestCategory == .hotel {
                print("Hotel: \(item.name ?? "Unknown")")
                print("Address: \(item.placemark.title ?? "")")
                // Fuzzy match item.name against brand taxonomy
            }
        }
    }
}
```

### Pros
- Free and unlimited
- No API key management
- Native iOS integration
- Reliable location data
- Works offline with cached data
- High-quality POI data in major markets

### Cons
- Brand data inconsistent (sometimes "Marriott", sometimes "Marriott Courtyard")
- Requires robust fuzzy matching
- Limited to Apple ecosystem
- Less control over search results

### Recommendation
**Best for MVP** - Use MapKit for hotel search, then fuzzy match against our brand taxonomy. Low cost, simple integration, good enough for initial launch.

---

## Option 2: Google Places API

### Capabilities
- Comprehensive global POI database
- Search via Place Autocomplete or Nearby Search
- Returns detailed place info:
  - Name
  - Address
  - Coordinates
  - Photos
  - Reviews
  - Types (lodging, hotel)
  - Business status

### Brand Identification
- **No explicit chain/brand field**
- Hotel name returned includes brand (similar to MapKit)
- Example response:
  ```json
  {
    "name": "Ritz-Carlton, Half Moon Bay",
    "formatted_address": "1 Miramontes Point Rd, Half Moon Bay, CA",
    "types": ["lodging", "point_of_interest"]
  }
  ```
- **Requires fuzzy matching**

### Pricing (as of 2025)
- **SKU: Place Details** - $17 per 1,000 requests (basic data)
- **SKU: Place Autocomplete** - $2.83 per 1,000 requests (session-based)
- **Free tier**: $200/month credit (~11,700 place details requests)
- **Typical usage**: If user searches 20 hotels/month, free tier covers ~580 users

### iOS Integration
Requires Google Places SDK for iOS or REST API calls.

```swift
import GooglePlaces

func searchHotel(query: String) {
    let filter = GMSAutocompleteFilter()
    filter.types = ["lodging"]

    GMSPlacesClient.shared().findAutocompletePredictions(
        fromQuery: query,
        filter: filter,
        sessionToken: nil
    ) { results, error in
        // Process results
    }
}
```

### Pros
- Excellent global coverage
- High-quality data
- Rich metadata (photos, reviews)
- Good documentation
- Autocomplete improves UX

### Cons
- **Costs money** after free tier
- Requires API key management
- Privacy considerations (Google tracking)
- Still requires fuzzy matching for brands
- Overkill for simple name/location search

### Recommendation
**Good for post-MVP** - Consider if MapKit data quality is insufficient or international expansion requires better coverage. Monitor costs carefully.

---

## Option 3: Amadeus Hotel Search API

### Capabilities
- Designed for travel industry
- Hotel Search API returns:
  - Hotel name
  - **Chain code** (e.g., MC = Marriott, HL = Hilton)
  - Address, coordinates
  - Star rating
  - Amenities
- Primarily for booking, but can be used for search

### Brand Identification
- **Best option** - Includes explicit chain codes
- Chain code mapping:
  - `MC` → Marriott
  - `HL` → Hilton
  - `HY` → Hyatt
  - etc.
- Would still need to map chain codes to specific brands (e.g., MC could be Marriott, Ritz-Carlton, Courtyard)

### Pricing
- **Free tier**: 2,000 API calls/month (Self-Service tier)
- **Test environment**: Unlimited (but not production data)
- **Enterprise tier**: Contact for pricing

### iOS Integration
RESTful API - requires custom networking:

```swift
func searchHotel(cityCode: String, hotelName: String) {
    let url = "https://test.api.amadeus.com/v3/shopping/hotel-offers"
    // Requires OAuth 2.0 authentication
    // Parse JSON response for chainCode
}
```

### Pros
- **Chain code data** - best for brand identification
- Free tier sufficient for MVP
- Industry-standard data
- Good for international hotels

### Cons
- Complex API (designed for booking workflows)
- Requires OAuth authentication
- Chain codes need mapping to specific brands
- Overkill for simple search
- Primarily focused on bookable hotels (may miss boutiques)

### Recommendation
**Consider for enhancement** - If brand identification accuracy is critical and fuzzy matching proves unreliable. Adds complexity but improves data quality.

---

## Option 4: Foursquare Places API

### Capabilities
- Places search API
- Returns:
  - Venue name
  - Category (hotel)
  - **Chains** field (sometimes populated)
  - Location, photos, tips

### Brand Identification
- Inconsistent chain data
- Some hotels have explicit chain links, most don't
- Example:
  ```json
  {
    "name": "Marriott Marquis",
    "categories": [{"name": "Hotel"}],
    "chains": [{"id": "ab4a36f0-7c6a", "name": "Marriott Hotels"}]
  }
  ```

### Pricing
- **Free tier**: 100,000 API calls/day (Developer plan)
- **Plus tier**: $0.003 per call after free tier

### Pros
- Generous free tier
- Simple REST API
- Some chain data available
- Good for urban areas

### Cons
- Chain data unreliable
- Less coverage than Google/Apple
- Still requires fuzzy matching
- Not hotel-specific

### Recommendation
**Not recommended** - MapKit or Google Places are better alternatives. Chain data not reliable enough to justify the integration effort.

---

## Option 5: Booking.com Affiliate API

### Capabilities
- Comprehensive hotel database
- Affiliate Content API provides:
  - Hotel details
  - **Hotel chain** (when available)
  - Ratings, reviews, photos

### Brand Identification
- Some properties include chain/brand info
- Not guaranteed for all hotels

### Pricing
- **Free** for affiliates (requires affiliate account)
- Revenue sharing model (earn commission on bookings)
- API access free but requires affiliate agreement

### Cons
- **Terms of Service** - Must be used for booking, not just information
- Affiliate agreement may prohibit non-booking use cases
- Data freshness concerns
- Integration complexity

### Recommendation
**Not recommended** - Terms of service likely prohibit our use case. Risk of account termination.

---

## Recommended Hybrid Approach

### Phase 1: MVP (MapKit + Fuzzy Matching)

```
User enters: "ritz carlton half moon"
         ↓
MapKit Search → Returns: "The Ritz-Carlton, Half Moon Bay"
         ↓
Fuzzy Match → Checks against brands.json
         ↓
Match Found: brand="ritz-carlton", portfolio="marriott-bonvoy"
         ↓
Show brand logo & colors, ask user to confirm
         ↓
Save hotel with brand metadata
```

**Implementation:**
1. Use `MKLocalSearch` for hotel search
2. Parse hotel name
3. Run through `BrandManager.matchBrand(hotelName:)`
4. If confidence > 70%, auto-fill brand
5. If confidence 50-70%, show suggestions
6. If confidence < 50%, tag as "Independent"
7. Allow manual brand override

### Phase 2: Enhancement (Add Google Places)

- For international hotels where MapKit coverage is weak
- Fallback if MapKit returns no results
- Use autocomplete for better UX

### Phase 3: Advanced (Consider Amadeus)

- If brand matching accuracy is insufficient
- Use chain codes to improve confidence
- May require subscription for high usage

---

## Testing Plan

### Test Dataset

Create a test set of 100 real hotel names:

| Hotel Name | Expected Brand | Expected Portfolio |
|------------|----------------|-------------------|
| The Ritz-Carlton, Half Moon Bay | The Ritz-Carlton | Marriott Bonvoy |
| Courtyard San Francisco Downtown | Courtyard | Marriott Bonvoy |
| Park Hyatt New York | Park Hyatt | World of Hyatt |
| Waldorf Astoria Beverly Hills | Waldorf Astoria | Hilton Honors |
| Holiday Inn Express Oakland | Holiday Inn Express | IHG One Rewards |
| Best Western Plus Bayside Hotel | Best Western Plus | Best Western Rewards |
| The Hoxton Williamsburg | Independent | Independent |

### Fuzzy Matching Algorithm Tests

1. **Exact match**: "Ritz-Carlton" → 95%+ confidence
2. **Abbreviated**: "JW Marriott" → 90%+ confidence
3. **With location**: "Courtyard San Francisco" → 85%+ confidence
4. **Partial**: "Holiday Inn" (not "Holiday Inn Express") → 60% confidence
5. **Ambiguous**: "Marriott" (could be many brands) → 40% confidence

### Success Criteria
- **>90% accuracy** for top 100 brands
- **<5% false positives** (wrong brand assignment)
- **<10% false negatives** (missed brand when it exists)

---

## Implementation Milestones

### Week 1: MapKit Integration
- [ ] Implement `MKLocalSearch` hotel search
- [ ] Parse and display search results
- [ ] Test with 20 sample hotels

### Week 2: Fuzzy Matching
- [ ] Implement `BrandManager.matchBrand()` algorithm
- [ ] Test with 100-hotel dataset
- [ ] Tune confidence thresholds
- [ ] Build user confirmation UI

### Week 3: Polish & Edge Cases
- [ ] Handle ambiguous matches
- [ ] Implement manual brand override
- [ ] Add "Independent" fallback
- [ ] Error handling and offline support

### Future: API Enhancement (Post-Launch)
- [ ] Evaluate real user data for match accuracy
- [ ] Consider Google Places for international
- [ ] Assess need for Amadeus chain codes
- [ ] Monitor API costs vs. user growth

---

## Decision Matrix

| Criteria | MapKit | Google Places | Amadeus | Foursquare |
|----------|--------|---------------|---------|------------|
| **Cost (MVP)** | ⭐⭐⭐⭐⭐ Free | ⭐⭐⭐⭐ Free tier | ⭐⭐⭐⭐ Free tier | ⭐⭐⭐⭐⭐ Free tier |
| **Brand Data** | ⭐⭐ Name only | ⭐⭐ Name only | ⭐⭐⭐⭐⭐ Chain codes | ⭐⭐⭐ Some chains |
| **Coverage** | ⭐⭐⭐⭐ Good US | ⭐⭐⭐⭐⭐ Excellent | ⭐⭐⭐⭐ Good | ⭐⭐⭐ Good urban |
| **iOS Integration** | ⭐⭐⭐⭐⭐ Native | ⭐⭐⭐⭐ SDK | ⭐⭐⭐ REST API | ⭐⭐⭐ REST API |
| **Privacy** | ⭐⭐⭐⭐⭐ Apple | ⭐⭐⭐ Google | ⭐⭐⭐⭐ Amadeus | ⭐⭐⭐⭐ Foursquare |
| **Simplicity** | ⭐⭐⭐⭐⭐ Very easy | ⭐⭐⭐⭐ Easy | ⭐⭐ Complex | ⭐⭐⭐ Moderate |

**Recommendation: MapKit for MVP**, evaluate Google Places post-launch based on user feedback.

---

**Research Date:** 2025-12-30
**Next Review:** Post-MVP launch (assess match accuracy with real data)
