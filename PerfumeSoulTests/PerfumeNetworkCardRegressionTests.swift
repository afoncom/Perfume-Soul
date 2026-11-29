import XCTest
@testable import PerfumeSoul

final class PerfumeNetworkCardRegressionTests: XCTestCase {
    func testNetworkCardRejectsLegacyFlatIdentity() {
        let data = Data(#"{"id":42,"perfumeName":"Blanche","brandName":"Byredo"}"#.utf8)
        XCTAssertThrowsError(try JSONDecoder().decode(PerfumeResponse.self, from: data))
    }

    func testNetworkCardRequiresCatalogBrandIdentity() {
        let data = Data(#"{"perfume":{"id":42,"name":"Blanche","brand":"Byredo"}}"#.utf8)
        XCTAssertThrowsError(try JSONDecoder().decode(PerfumeResponse.self, from: data))
    }
}
