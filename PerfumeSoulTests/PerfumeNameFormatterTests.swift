import XCTest
@testable import PerfumeSoul

final class PerfumeNameFormatterTests: XCTestCase {
    func testDoesNotRepeatBrandAlreadyInName() {
        for (brand, name, expected) in [("Dior", "Miss Dior", "Miss Dior"), (" DIOR ", " miss dior ", "miss dior")] {
            XCTAssertEqual(PerfumeNameFormatter.nameWithBrand(Perfume(id: 1, name: name, brand: brand)), expected)
        }
    }

    func testAddsOnlyMissingNonemptyBrandAfterTrimming() {
        for (brand, name, expected) in [
            (" Dior ", " Sauvage ", "Dior Sauvage"), (" ", " Sauvage ", "Sauvage"), (" Dior ", " ", "Dior")
        ] {
            XCTAssertEqual(PerfumeNameFormatter.nameWithBrand(Perfume(id: 1, name: name, brand: brand)), expected)
        }
    }
}
