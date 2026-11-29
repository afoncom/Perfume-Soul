import XCTest
@testable import PerfumeSoul

final class SharedModelsTests: XCTestCase {
    func testMatchingEndpointsKeepTheSameFlatProfileAndDistinctFilters() async throws {
        let calculation = ProfileCalculation(
            natalChart: NatalChart(
                sun: ZodiacPlacement(sign: .aries, longitude: 0),
                moon: ZodiacPlacement(sign: .taurus, longitude: 30),
                ascendant: ZodiacPlacement(sign: .gemini, longitude: 60)
            ),
            elementBalance: ElementBalance(fire: 10, earth: 20, air: 30, water: 40)
        )
        let profile = PerfumeMatchingProfile(calculation: calculation)
        let personal = PersonalRecommendationsRequest(profile: profile)
        let daily = DailyPerfumeRequest(profile: profile, excludedPerfumeIDs: [5], lastShownBrand: "Byredo", limit: 3)
        let manager = SharedModelsRequestManager()
        _ = try await WeeklyRecommendationsServiceImpl(requestManager: manager).fetchCandidates(
            calculation: calculation, excludedPerfumeIDs: [6], limit: 3
        )
        let recommendedData = await manager.body
        let objects = try [personal.httpBody, daily.httpBody, recommendedData].map { data in
            try XCTUnwrap(JSONSerialization.jsonObject(with: XCTUnwrap(data)) as? [String: Any])
        }
        for object in objects {
            XCTAssertEqual(object["sun"] as? String, "aries")
            XCTAssertEqual(object["moon"] as? String, "taurus")
            XCTAssertEqual(object["ascendant"] as? String, "gemini")
            XCTAssertEqual(object["elementBalance"] as? [String: Int], ["fire": 10, "earth": 20, "air": 30, "water": 40])
            XCTAssertNil(object["profile"])
        }
        XCTAssertNil(objects[0]["excludedPerfumeIDs"])
        XCTAssertEqual(objects[1]["excludedPerfumeIDs"] as? [Int], [5])
        XCTAssertEqual(objects[1]["lastShownBrand"] as? String, "Byredo")
        XCTAssertEqual(objects[2]["excludedPerfumeIDs"] as? [Int], [6])
        XCTAssertNil(objects[2]["lastShownBrand"])
        let path = await manager.path
        XCTAssertEqual(path, "/recommended-perfumes/candidates")
    }

    func testSharedPagePreservesCardsAndPagination() throws {
        let json = #"{"items":[{"perfume":{"id":42,"name":"Blanche","brand":"Byredo","brandID":7}}],"hasMore":true}"#
        let response = try JSONDecoder().decode(PerfumePageResponse.self, from: Data(json.utf8))
        let page = PerfumePage(items: response.items.map(Perfume.init(response:)), hasMore: response.hasMore)
        XCTAssertTrue(page.hasMore)
        XCTAssertEqual(page.items, [Perfume(id: 42, name: "Blanche", brand: "Byredo", brandID: 7)])
    }
}

private actor SharedModelsRequestManager: RequestManager {
    var body: Data?
    var path: String?
    func sendRequest<Response: Decodable>(request: Request) async throws -> Response {
        body = request.httpBody
        path = request.path
        return try JSONDecoder().decode(Response.self, from: Data("[]".utf8))
    }
}
