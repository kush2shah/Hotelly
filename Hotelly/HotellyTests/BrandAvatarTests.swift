import Testing
@testable import Hotelly

struct BrandAvatarTests {

    @Test func initialsForTwoWordName() {
        #expect(BrandAvatar.initials(for: "Park Hyatt") == "PH")
    }

    @Test func initialsForSingleWordName() {
        #expect(BrandAvatar.initials(for: "Sheraton") == "SH")
    }

    @Test func initialsForThreeWordNameUsesFirstTwoWords() {
        #expect(BrandAvatar.initials(for: "The Luxury Collection") == "TL")
    }

    @Test func lightPrimaryColorPrefersDarkText() {
        // La Quinta / Days Inn use gold (#FFD700); white text would be illegible.
        let gold = ColorPalette(primary: "#FFD700", secondary: "#000000", accent: "#FFFFFF")
        #expect(gold.primaryPrefersDarkText)
    }

    @Test func darkPrimaryColorPrefersWhiteText() {
        let navy = ColorPalette(primary: "#1C1F2A", secondary: "#FFFFFF", accent: "#FFFFFF")
        #expect(!navy.primaryPrefersDarkText)
    }
}
