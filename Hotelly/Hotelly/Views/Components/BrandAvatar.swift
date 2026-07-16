import SwiftUI

/// Square avatar for a hotel brand: brand color with initials, or a
/// generic building glyph when no brand is known.
struct BrandAvatar: View {
    let brand: HotelBrand?
    var size: CGFloat = 50

    var body: some View {
        ZStack {
            if let brand {
                brand.colorPalette.primaryColor()
                Text(Self.initials(for: brand.name))
                    .font(.system(size: size * 0.34, weight: .bold))
                    .foregroundColor(brand.colorPalette.primaryPrefersDarkText ? .black : .white)
            } else {
                Color(.systemGray5)
                Image(systemName: "building.2")
                    .font(.system(size: size * 0.4))
                    .foregroundColor(.secondary)
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: size * 0.16))
        // Decorative: every call site shows the brand name as adjacent text.
        .accessibilityHidden(true)
    }

    static func initials(for name: String) -> String {
        let words = name.split(separator: " ")
        if words.count >= 2 {
            return String(words[0].prefix(1) + words[1].prefix(1)).uppercased()
        }
        return String(name.prefix(2)).uppercased()
    }
}

#Preview {
    HStack {
        BrandAvatar(brand: nil)
        BrandAvatar(brand: nil, size: 28)
    }
}
