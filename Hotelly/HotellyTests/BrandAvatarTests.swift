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
}
