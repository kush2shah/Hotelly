//
//  Item.swift
//  Hotelly
//
//  Created by Kush Shah on 12/30/25.
//

import Foundation
import SwiftData
import CoreLocation

@Model
final class HotelStay {
    var name: String
    var address: String
    var city: String
    var latitude: Double
    var longitude: Double
    var brandId: String?
    var portfolioId: String?
    var phoneNumber: String?
    var websiteURL: String?
    var stayDate: Date
    var createdAt: Date

    init(
        name: String,
        address: String,
        city: String,
        latitude: Double,
        longitude: Double,
        brandId: String? = nil,
        portfolioId: String? = nil,
        phoneNumber: String? = nil,
        websiteURL: String? = nil,
        stayDate: Date = Date()
    ) {
        self.name = name
        self.address = address
        self.city = city
        self.latitude = latitude
        self.longitude = longitude
        self.brandId = brandId
        self.portfolioId = portfolioId
        self.phoneNumber = phoneNumber
        self.websiteURL = websiteURL
        self.stayDate = stayDate
        self.createdAt = Date()
    }

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}
