import XCTest
@testable import PerfumeSoul

final class PersonalRecommendationsPresenterTests: XCTestCase {
    func testOnAppearPreservesRecommendationFields() async throws {
        let viewModel = PersonalRecommendationsViewModel()
        let presenter = PersonalRecommendationsPresenterImpl(
            viewModel: viewModel,
            router: PersonalRecommendationsRouterMock(),
            service: PersonalRecommendationsServiceMock(),
            profileCalculation: try makeCalculation(),
            isPresentedInOnboarding: false,
            personalRecommendationIDsStorage: PersonalRecommendationIDsStorageMock(),
            weeklyRecommendationsStateStorage: makeRecommendedStateStorage()
        )

        await presenter.onAppear()

        guard case let .content(sections) = viewModel.state else {
            return XCTFail("Expected personal perfume content")
        }

        XCTAssertEqual(sections.first?.perfumes.first?.id, 42)
        XCTAssertEqual(sections.first?.perfumes.first?.marketSegment, .luxury)
        XCTAssertEqual(sections.first?.perfumes.first?.matchingNoteKeys, ["bergamot"])
    }

    @MainActor
    func testPerfumeTappedOpensExistingDetailsForSelectedItem() throws {
        let router = PersonalRecommendationsRouterMock()
        let presenter = PersonalRecommendationsPresenterImpl(
            viewModel: PersonalRecommendationsViewModel(),
            router: router,
            service: PersonalRecommendationsServiceMock(),
            profileCalculation: try makeCalculation(),
            isPresentedInOnboarding: false,
            personalRecommendationIDsStorage: PersonalRecommendationIDsStorageMock(),
            weeklyRecommendationsStateStorage: makeRecommendedStateStorage()
        )

        presenter.perfumeTapped(
            PersonalRecommendation(perfume: Perfume(id: 42, name: "Test Perfume", brand: "Test Brand"), marketSegment: .luxury, matchPercentage: 95, longevityScore: nil, sillageScore: nil)
        )

        XCTAssertEqual(router.shownPerfume, Perfume(id: 42, name: "Test Perfume", brand: "Test Brand"))
    }
}

private final class PersonalRecommendationsRouterMock: PersonalRecommendationsRouter {
    var shownPerfume: Perfume?

    func finishOnboarding() { }
    func showPerfumeDetailsScreen(perfume: Perfume) { shownPerfume = perfume }
}

private final class PersonalRecommendationsServiceMock: PersonalRecommendationsService {
    func fetchPersonalRecommendations(profile: PerfumeMatchingProfile) async throws -> [PersonalRecommendation] {
        [PersonalRecommendation(perfume: Perfume(id: 42, name: "Test Perfume", brand: "Test Brand"), marketSegment: .luxury, matchPercentage: 95, longevityScore: nil, sillageScore: nil, matchingNoteKeys: ["bergamot"])]
    }
}

private final class PersonalRecommendationIDsStorageMock: PersonalRecommendationIDsStorage {
    func loadPerfumeIDs() -> [Int] { [] }
    func savePerfumeIDs(_ perfumeIDs: [Int]) { }
    func clear() { }
}

extension PersonalRecommendationsPresenterTests {
    private func makeRecommendedStateStorage() -> ViewStateStorage<WeeklyRecommendationsState> {
        ViewStateStorage(
            userDefaults: UserDefaults(suiteName: "tests.cards.\(UUID().uuidString)")!,
            storableKey: "tests.recommendedPerfume.\(UUID().uuidString)"
        )
    }

    private func makeCalculation() throws -> ProfileCalculation {
        try JSONDecoder().decode(ProfileCalculation.self, from: Data("""
        { "natalChart": { "sun": { "sign": "aries", "longitude": 0 }, "moon": { "sign": "taurus", "longitude": 30 }, "ascendant": { "sign": "gemini", "longitude": 60 } }, "elementBalance": { "fire": 25, "earth": 25, "air": 25, "water": 25 } }
        """.utf8))
    }
}
