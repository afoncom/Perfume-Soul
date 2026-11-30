import XCTest

@testable import PerfumeSoul

final class PerfumeCardTests: XCTestCase {
    func testOneCardDecoderPrefersCatalogCardOverLegacyFields() throws {
        let json = """
            {"id":99,"name":"Old name","perfumeName":"Old perfume","brandName":"Old brand",
            "perfume":{"id":42,"name":"Blanche","brand":"Byredo","brandID":7}}
            """
        let response = try JSONDecoder().decode(PerfumeResponse.self, from: Data(json.utf8))
        XCTAssertEqual(Perfume(response: response), Perfume(id: 42, name: "Blanche", brand: "Byredo", brandID: 7))
    }

    func testLegacyLocalCardKeepsNameAndBrandWithoutInventingBrandID() throws {
        let json = #"{"id":42,"perfumeName":"Blanche","brandName":"Byredo"}"#
        let perfume = try JSONDecoder().decode(Perfume.self, from: Data(json.utf8))
        XCTAssertEqual(perfume.name, "Blanche")
        XCTAssertEqual(perfume.brand, "Byredo")
        XCTAssertNil(perfume.brandID)
    }
    func testEveryEndpointUsesTheSameCardMapper() throws {
        let card = #"{"id":42,"name":"Blanche","brand":"Byredo","brandID":7}"#
        let wrapper = "{\"perfume\":\(card)}"
        let page = "{\"items\":[\(wrapper)],\"hasMore\":false}"
        let decoder = JSONDecoder()
        let catalog = try decoder.decode(CatalogPageResponse.self, from: Data(page.utf8))
        let search = try decoder.decode(SearchPerfumePageResponse.self, from: Data(page.utf8))
        let similarJSON = "{\"perfume\":\(card),\"matchingNotes\":[],\"matchPercentage\":92}"
        let similar = try decoder.decode(PerfumeRecommendationResponse.self, from: Data(similarJSON.utf8))
        let personalJSON = "{\"perfume\":\(card),\"marketSegment\":\"daily\",\"matchPercentage\":92}"
        let personal = try decoder.decode(PersonalPerfumeResponse.self, from: Data(personalJSON.utf8))
        let dailyJSON = "{\"perfume\":\(card),\"natalScore\":0.92}"
        let daily = try decoder.decode(DailyPerfumeCandidateResponse.self, from: Data(dailyJSON.utf8))
        let expected = Perfume(id: 42, name: "Blanche", brand: "Byredo", brandID: 7)
        XCTAssertEqual(catalog.items.map(Perfume.init(response:)), [expected])
        XCTAssertEqual(search.items.map(Perfume.init(response:)), [expected])
        XCTAssertEqual(PerfumeRecommendation(response: similar).perfume, expected)
        XCTAssertEqual(PersonalPerfumeRecommendation(response: personal).perfume, expected)
        XCTAssertEqual(DailyPerfumeCandidate(response: daily).perfume, expected)
    }

}
