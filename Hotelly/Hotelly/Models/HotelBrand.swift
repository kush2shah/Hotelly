//
//  HotelBrand.swift
//  Hotelly
//
//  Created on 2025-12-30.
//

import Foundation
import SwiftUI

/// Represents a specific hotel brand within a portfolio
struct HotelBrand: Codable, Identifiable, Hashable {
    let id: String
    let name: String
    let tier: BrandTier
    let logoAsset: String
    let colorPalette: ColorPalette
    let searchAliases: [String]

    enum CodingKeys: String, CodingKey {
        case id, name, tier, logoAsset, colorPalette, searchAliases
    }
}

/// Hotel brand tier classification based on STR (Smith Travel Research) standards
enum BrandTier: String, Codable {
    case luxury = "luxury"
    case upperUpscale = "upper-upscale"
    case upscale = "upscale"
    case upperMidscale = "upper-midscale"
    case midscale = "midscale"
    case economy = "economy"
    case unclassified = "unclassified"

    var displayName: String {
        switch self {
        case .luxury: return "Luxury"
        case .upperUpscale: return "Upper Upscale"
        case .upscale: return "Upscale"
        case .upperMidscale: return "Upper Midscale"
        case .midscale: return "Midscale"
        case .economy: return "Economy"
        case .unclassified: return "Unclassified"
        }
    }
}

/// Brand color palette for UI theming
struct ColorPalette: Codable, Hashable {
    let primary: String
    let secondary: String
    let accent: String

    /// Convert hex color string to SwiftUI Color
    func primaryColor() -> Color {
        Color(hex: primary) ?? .blue
    }

    func secondaryColor() -> Color {
        Color(hex: secondary) ?? .gray
    }

    func accentColor() -> Color {
        Color(hex: accent) ?? .white
    }
}

// MARK: - Color Extension for Hex Support
extension Color {
    init?(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            return nil
        }

        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue:  Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}
