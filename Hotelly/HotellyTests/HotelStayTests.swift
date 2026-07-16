import Testing
import Foundation
@testable import Hotelly

struct HotelStayTests {

    private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        Calendar.current.date(from: DateComponents(year: year, month: month, day: day))!
    }

    private func makeStay(checkIn: Date, checkOut: Date) -> HotelStay {
        HotelStay(
            name: "Test Hotel",
            address: "1 Main St, Austin, TX",
            city: "Austin, TX",
            country: "United States",
            latitude: 30.27,
            longitude: -97.74,
            checkInDate: checkIn,
            checkOutDate: checkOut
        )
    }

    @Test func oneNightStay() {
        let stay = makeStay(checkIn: date(2026, 6, 1), checkOut: date(2026, 6, 2))
        #expect(stay.nights == 1)
    }

    @Test func twoWeekStay() {
        let stay = makeStay(checkIn: date(2026, 6, 1), checkOut: date(2026, 6, 15))
        #expect(stay.nights == 14)
    }

    @Test func sameDayStayCountsAsOneNight() {
        let stay = makeStay(checkIn: date(2026, 6, 1), checkOut: date(2026, 6, 1))
        #expect(stay.nights == 1)
    }

    @Test func stayWithFutureCheckOutIsUpcoming() {
        let stay = makeStay(checkIn: date(2026, 6, 18), checkOut: date(2026, 6, 22))
        #expect(stay.isUpcoming(asOf: date(2026, 6, 10)))
        #expect(stay.isUpcoming(asOf: date(2026, 6, 20)))   // mid-stay still shows as upcoming
        #expect(!stay.isUpcoming(asOf: date(2026, 6, 23)))
    }

    @Test func noonNormalizationPinsCalendarDay() {
        let calendar = Calendar.current
        let picked = calendar.date(from: DateComponents(year: 2026, month: 6, day: 18, hour: 0, minute: 0))!
        let normalized = HotelStay.noon(of: picked)
        #expect(calendar.component(.hour, from: normalized) == 12)
        #expect(calendar.component(.day, from: normalized) == 18)
    }
}
