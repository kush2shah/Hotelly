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

    /// Whether the primary color is light enough that overlaid text must be
    /// dark to stay readable (e.g. gold brands like La Quinta, Days Inn).
    var primaryPrefersDarkText: Bool {
        guard let rgb = Self.rgbComponents(hex: primary) else { return false }
        let luminance = 0.299 * rgb.r + 0.587 * rgb.g + 0.114 * rgb.b
        return luminance > 0.6
    }

    private static func rgbComponents(hex: String) -> (r: Double, g: Double, b: Double)? {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        guard Scanner(string: cleaned).scanHexInt64(&int) else { return nil }
        switch cleaned.count {
        case 3:
            return (Double((int >> 8) * 17) / 255, Double((int >> 4 & 0xF) * 17) / 255, Double((int & 0xF) * 17) / 255)
        case 6:
            return (Double(int >> 16) / 255, Double(int >> 8 & 0xFF) / 255, Double(int & 0xFF) / 255)
        case 8:
            return (Double(int >> 16 & 0xFF) / 255, Double(int >> 8 & 0xFF) / 255, Double(int & 0xFF) / 255)
        default:
            return nil
        }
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
