import Foundation
import SwiftData
import CoreLocation

@Model
final class HotelStay {
    var name: String
    var address: String
    var city: String
    var country: String
    var latitude: Double
    var longitude: Double
    var brandId: String?
    var portfolioId: String?
    var phoneNumber: String?
    var websiteURL: String?
    var checkInDate: Date
    var checkOutDate: Date
    var notes: String?
    var rating: Int?
    var createdAt: Date

    init(
        name: String,
        address: String,
        city: String,
        country: String,
        latitude: Double,
        longitude: Double,
        brandId: String? = nil,
        portfolioId: String? = nil,
        phoneNumber: String? = nil,
        websiteURL: String? = nil,
        checkInDate: Date,
        checkOutDate: Date,
        notes: String? = nil,
        rating: Int? = nil
    ) {
        self.name = name
        self.address = address
        self.city = city
        self.country = country
        self.latitude = latitude
        self.longitude = longitude
        self.brandId = brandId
        self.portfolioId = portfolioId
        self.phoneNumber = phoneNumber
        self.websiteURL = websiteURL
        self.checkInDate = checkInDate
        self.checkOutDate = checkOutDate
        self.notes = notes
        self.rating = rating
        self.createdAt = Date()
    }

    /// Whole nights between check-in and check-out; a stay is always at least 1 night.
    var nights: Int {
        let calendar = Calendar.current
        let days = calendar.dateComponents(
            [.day],
            from: calendar.startOfDay(for: checkInDate),
            to: calendar.startOfDay(for: checkOutDate)
        ).day ?? 0
        return max(1, days)
    }

    /// A stay is upcoming (shown in the Upcoming timeline section, excluded
    /// from passport stats) until its check-out date has passed.
    func isUpcoming(asOf date: Date = Date()) -> Bool {
        checkOutDate > date
    }

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    /// Stay dates are persisted at 12:00 local so the calendar day they
    /// represent survives timezone changes (±12h of slack on either side).
    static func noon(of date: Date) -> Date {
        Calendar.current.date(bySettingHour: 12, minute: 0, second: 0, of: date) ?? date
    }
}
