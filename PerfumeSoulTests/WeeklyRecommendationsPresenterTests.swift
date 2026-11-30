import XCTest
@testable import PerfumeSoul

final class WeeklyRecommendationsPresenterTests: XCTestCase {
    private var defaults: UserDefaults!
    private var suite: String!

    override func setUp() {
        super.setUp()
        suite = "WeeklyRecommendationsPresenterTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suite)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suite)
        super.tearDown()
    }

    @MainActor
    func testOfflineReserveRefillPreservesUnavailableVisibleCard() async throws {
        let profile = makeProfile()
        let storage = makeStorage()
        storage.saveState(WeeklyRecommendationsState(
            perfumes: [card(42)],
            reservePerfumes: [card(44)],
            topPerfumeIDs: [],
            profileCalculationCacheKey: profile.profileCalculationCacheKey,
            weekKey: currentWeekKey()
        ))
        let store = PerfumeStore(userDefaults: defaults)
        store.clear()
        store.save([card(44)])
        let viewModel = WeeklyRecommendationsViewModel()
        let service = WeeklyCandidatesStub(candidates: nil)
        await makePresenter(viewModel: viewModel, service: service, profile: profile, storage: storage)
            .loadWeeklyRecommendations()

        XCTAssertEqual(viewModel.state, .content([card(44)]))
        let state = try XCTUnwrap(storage.loadState())
        XCTAssertEqual(state.perfumeIDs, [42, 44])
        store.save([card(42)])
        XCTAssertEqual(makeStorage().loadState()?.perfumes, [card(42), card(44)])
    }

    @MainActor
    func testCandidateRefillPreservesUnavailableVisibleCard() async throws {
        let profile = makeProfile()
        let storage = makeStorage()
        storage.saveState(WeeklyRecommendationsState(
            perfumes: [card(42)],
            reservePerfumes: [],
            topPerfumeIDs: [],
            profileCalculationCacheKey: profile.profileCalculationCacheKey,
            weekKey: currentWeekKey()
        ))
        let store = PerfumeStore(userDefaults: defaults)
        store.clear()
        let service = WeeklyCandidatesStub(candidates: [PerfumeCandidate(perfume: card(44), natalScore: 1)])
        await makePresenter(viewModel: WeeklyRecommendationsViewModel(), service: service, profile: profile, storage: storage)
            .loadWeeklyRecommendations()

        XCTAssertEqual(storage.loadState()?.perfumeIDs, [42, 44])
        store.save([card(42)])
        XCTAssertEqual(makeStorage().loadState()?.perfumes, [card(42), card(44)])
    }

    @MainActor
    func testSavedEntryWithoutCachedCardIsExcludedFromRequestAndResults() async throws {
        PerfumeCollectionStorageImpl(userDefaults: defaults).saveState(PerfumeCollectionState(
            savedPerfumes: [], dislikedPerfumeIDs: [], entries: [PerfumeCollectionEntry(perfumeID: 71)]
        ))
        let service = WeeklyCandidatesStub(candidates: [
            PerfumeCandidate(perfume: card(71), natalScore: 1),
            PerfumeCandidate(perfume: card(72), natalScore: 1)
        ])
        let storage = makeStorage()
        let viewModel = WeeklyRecommendationsViewModel()
        await makePresenter(viewModel: viewModel, service: service, profile: makeProfile(), storage: storage)
            .loadWeeklyRecommendations()

        XCTAssertEqual(service.requestedExclusions, [71])
        XCTAssertEqual(storage.loadState()?.perfumeIDs, [72])
        XCTAssertEqual(viewModel.state, .content([card(72)]))
    }

    private func card(_ id: Int) -> Perfume {
        Perfume(id: id, name: "Perfume \(id)", brand: "House", brandID: 7)
    }

    private func makeStorage() -> ViewStateStorage<WeeklyRecommendationsState> {
        ViewStateStorage(userDefaults: defaults, storableKey: "weekly")
    }

    private func currentWeekKey() -> String {
        let parts = Calendar(identifier: .iso8601).dateComponents([.yearForWeekOfYear, .weekOfYear], from: Date())
        return "\(parts.yearForWeekOfYear ?? 0)-\(parts.weekOfYear ?? 0)"
    }

    private func makeProfile() -> Profile {
        Profile(
            name: "Alex",
            birthDate: "01.01.1990",
            birthTime: "12:00",
            birthPlace: "Madrid",
            birthLatitude: 40.4168,
            birthLongitude: -3.7038,
            birthTimeZoneIdentifier: "Europe/Madrid"
        )
            .withProfileCalculation(ProfileCalculation(
                natalChart: NatalChart(
                    sun: ZodiacPlacement(sign: .aquarius, longitude: 0),
                    moon: ZodiacPlacement(sign: .aquarius, longitude: 0),
                    ascendant: ZodiacPlacement(sign: .aquarius, longitude: 0)
                ),
                elementBalance: ElementBalance(fire: 0, earth: 0, air: 100, water: 0)
            ))
    }

    private func makePresenter(
        viewModel: WeeklyRecommendationsViewModel,
        service: WeeklyCandidatesStub,
        profile: Profile,
        storage: ViewStateStorage<WeeklyRecommendationsState>
    ) -> WeeklyRecommendationsPresenterImpl {
        WeeklyRecommendationsPresenterImpl(
            viewModel: viewModel,
            service: service,
            profileService: WeeklyProfileStub(profile: profile),
            collectionService: PerfumeCollectionServiceImpl(storage: PerfumeCollectionStorageImpl(userDefaults: defaults)),
            personalRecommendationIDsStorage: PersonalRecommendationIDsStorageImpl(userDefaults: defaults),
            stateStorage: storage,
            router: WeeklyRouterStub()
        )
    }
}

private final class WeeklyCandidatesStub: WeeklyRecommendationsService {
    let candidates: [PerfumeCandidate]?
    private(set) var requestedExclusions: [Int]?
    init(candidates: [PerfumeCandidate]?) { self.candidates = candidates }
    func fetchCandidates(calculation: ProfileCalculation, excludedPerfumeIDs: [Int], limit: Int) async throws -> [PerfumeCandidate] {
        requestedExclusions = excludedPerfumeIDs
        guard let candidates else { throw URLError(.notConnectedToInternet) }
        return candidates
    }
}

private final class WeeklyProfileStub: ProfileService {
    let profile: Profile
    init(profile: Profile) { self.profile = profile }
    func loadProfile() async -> Profile? { profile }
    func saveProfile(_ profile: Profile) { }
    func replaceProfile(_ profile: Profile) async { }
    func deleteProfile(_ profile: Profile) async { }
}

private final class WeeklyRouterStub: WeeklyRecommendationsRouter {
    @MainActor func showPerfumeDetailsScreen(perfume: Perfume) { }
}
