import XCTest
@testable import PerfumeSoul

final class PersonalPerfumePresenterTests: XCTestCase {
    func testOnAppearPreservesResponseIDInPersonalPerfumeItem() async throws {
        let viewModel = PersonalPerfumeViewModel()
        let presenter = PersonalPerfumePresenterImpl(
            viewModel: viewModel,
            router: PersonalPerfumeRouterMock(),
            service: PersonalPerfumeServiceMock(),
            profileCalculation: try makeCalculation(),
            isPresentedInOnboarding: false,
            topStorage: PersonalPerfumeTopStorageMock(),
            recommendedStateStorage: makeRecommendedStateStorage()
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
        let router = PersonalPerfumeRouterMock()
        let presenter = PersonalPerfumePresenterImpl(
            viewModel: PersonalPerfumeViewModel(),
            router: router,
            service: PersonalPerfumeServiceMock(),
            profileCalculation: try makeCalculation(),
            isPresentedInOnboarding: false,
            topStorage: PersonalPerfumeTopStorageMock(),
            recommendedStateStorage: makeRecommendedStateStorage()
        )

        presenter.perfumeTapped(
            PersonalPerfumeRecommendation(perfume: Perfume(id: 42, name: "Test Perfume", brand: "Test Brand"), marketSegment: .luxury, matchPercentage: 95, longevityScore: nil, sillageScore: nil)
        )

        XCTAssertEqual(router.shownPerfume, Perfume(id: 42, name: "Test Perfume", brand: "Test Brand"))
    }
}

private final class PersonalPerfumeRouterMock: PersonalPerfumeRouter {
    var shownPerfume: Perfume?

    func finishOnboarding() { }
    func showPerfumeDetailsScreen(perfume: Perfume) { shownPerfume = perfume }
}

private final class PersonalPerfumeServiceMock: PersonalPerfumeService {
    func requestPersonalPerfumes(profile: PerfumeMatchingProfile) async throws -> [PersonalPerfumeRecommendation] {
        [PersonalPerfumeRecommendation(perfume: Perfume(id: 42, name: "Test Perfume", brand: "Test Brand"), marketSegment: .luxury, matchPercentage: 95, longevityScore: nil, sillageScore: nil, matchingNoteKeys: ["bergamot"])]
    }
}

private final class PersonalPerfumeTopStorageMock: PersonalPerfumeTopStorage {
    func loadPerfumeIDs() -> [Int] { [] }
    func savePerfumeIDs(_ perfumeIDs: [Int]) { }
    func clear() { }
}

extension PersonalPerfumePresenterTests {
    private func makeRecommendedStateStorage() -> ViewStateStorage<RecommendedPerfumeState> {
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
