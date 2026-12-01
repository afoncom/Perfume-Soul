import XCTest
@testable import PerfumeSoul

final class DailyPerfumePresenterTests: XCTestCase {
    @MainActor
    func testSavedEntryWithoutCachedCardIsExcludedFromRequest() async throws {
        let suite = "tests.daily.partial-cache.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let collectionStorage = PerfumeCollectionStorageImpl(userDefaults: defaults)
        collectionStorage.saveState(PerfumeCollectionState(
            savedPerfumes: [], dislikedPerfumeIDs: [], entries: [PerfumeCollectionEntry(perfumeID: 71)]
        ))
        let service = DailyPerfumeServiceMock(candidates: [])
        let presenter = DailyPerfumePresenterImpl(
            viewModel: DailyPerfumeViewModel(),
            router: DailyPerfumeRouterMock(),
            service: service,
            profileService: DailyPerfumeProfileServiceMock(profile: makeProfile()),
            stateStorage: ViewStateStorage(userDefaults: defaults, storableKey: "daily"),
            collectionService: PerfumeCollectionServiceImpl(storage: collectionStorage),
            dayKeyProvider: DailyPerfumeDayKeyProviderMock(),
            selectionService: DailyPerfumeSelectionServiceImpl(randomSource: DailyPerfumeRandomSourceMock(value: 0.5))
        )
        await presenter.loadDailyPerfume()

        XCTAssertEqual(service.requests.first?.excludedPerfumeIDs, [71])
    }

    @MainActor
    func testDeletedProfileIsNotRestoredByDelayedSuccessOrFailureAfterScreenCancellation() async {
        for fails in [false, true] {
            let profileService = DailyPerfumeProfileServiceMock(profile: makeProfile())
            let storage = makeStorage()
            let service = DailyPerfumeServiceMock(candidates: [], suspendsRequests: true)
            let started = expectation(description: "Request started")
            service.onRequest = { _ in started.fulfill() }
            let viewModel = DailyPerfumeViewModel()
            let presenter = makePresenter(
                viewModel: viewModel, service: service, storage: storage, profileService: profileService
            )
            let load = Task { await presenter.loadDailyPerfume() }
            await fulfillment(of: [started], timeout: 2)

            profileService.profile = nil
            storage.clearState()
            load.cancel()
            if fails {
                service.failRequests(with: URLError(.notConnectedToInternet))
            } else {
                service.resumeRequests(with: [makeCandidate(id: 7, score: 0.8)])
            }
            await load.value

            XCTAssertNil(storage.loadState())
            XCTAssertEqual(viewModel.state, .missingProfile)
            XCTAssertFalse(viewModel.isLoading)
        }
    }

    @MainActor
    func testReminderQueuesNewDayAndDoesNotPersistTheDelayedPreviousDayResult() async {
        await checkQueuedReminder(cancelsFirstLoad: false)
    }

    @MainActor
    func testQueuedReminderLoadsNewDayAfterFirstCallerIsCancelled() async {
        await checkQueuedReminder(cancelsFirstLoad: true)
    }

    @MainActor
    func testCurrentRequestCancellationShowsRetryBeforeAnotherResolve() async {
        for error in [CancellationError(), URLError(.cancelled)] as [Error] {
            let storage = makeStorage()
            let service = DailyPerfumeServiceMock(responses: [
                .failure(error), .success([makeCandidate(id: 9, score: 0.8)])
            ])
            let viewModel = DailyPerfumeViewModel()
            let presenter = makePresenter(viewModel: viewModel, service: service, storage: storage)

            await presenter.loadDailyPerfume()

            XCTAssertEqual(viewModel.state, .failed)
            XCTAssertFalse(viewModel.isLoading)
            XCTAssertNil(storage.loadState()?.currentPerfume)

            await presenter.retryTapped()

            XCTAssertEqual(viewModel.state, .content(makeSummary(id: 9), .pending))
            XCTAssertEqual(storage.loadState()?.currentPerfume?.id, 9)
        }
    }

    @MainActor
    func testCancelledRequestWithQueuedReplacementKeepsLoadingUntilReplacementFinishes() async {
        let storage = makeStorage()
        let service = DailyPerfumeServiceMock(candidates: [], suspendsRequests: true)
        let firstStarted = expectation(description: "First request started")
        let replacementStarted = expectation(description: "Queued replacement started")
        service.onRequest = { count in
            if count == 1 { firstStarted.fulfill() }
            if count == 2 { replacementStarted.fulfill() }
        }
        let viewModel = DailyPerfumeViewModel()
        let presenter = makePresenter(viewModel: viewModel, service: service, storage: storage)
        let load = Task { await presenter.loadDailyPerfume() }
        await fulfillment(of: [firstStarted], timeout: 2)
        await presenter.loadDailyPerfume()

        service.failRequests(with: URLError(.cancelled))
        await fulfillment(of: [replacementStarted], timeout: 2)

        XCTAssertEqual(viewModel.state, .loading)
        XCTAssertTrue(viewModel.isLoading)
        service.resumeRequests(with: [makeCandidate(id: 9, score: 0.8)])
        await load.value

        XCTAssertEqual(viewModel.state, .content(makeSummary(id: 9), .pending))
        XCTAssertEqual(storage.loadState()?.currentPerfume?.id, 9)
    }

    @MainActor
    private func checkQueuedReminder(cancelsFirstLoad: Bool) async {
        var state = makeState()
        state.dayKey = "2026-11-20"
        state.currentPerfume = nil
        state.currentReaction = nil
        state.shownPerfumeIDs = []
        let storage = makeStorage(state: state)
        let service = DailyPerfumeServiceMock(candidates: [], suspendsRequests: true)
        let clock = DailyPerfumeDayKeyProviderMock(dayKey: "2026-11-21")
        let firstStarted = expectation(description: "Previous day request started")
        let secondStarted = expectation(description: "New day request started")
        service.onRequest = { count in
            if count == 1 { firstStarted.fulfill() }
            if count == 2 { secondStarted.fulfill() }
        }
        let viewModel = DailyPerfumeViewModel()
        let presenter = makePresenter(
            viewModel: viewModel, service: service, storage: storage, dayKeyProvider: clock
        )
        let firstLoad = Task { await presenter.loadDailyPerfume() }
        await fulfillment(of: [firstStarted], timeout: 2)

        clock.dayKey = "2026-11-22"
        presenter.notificationOpened()
        await presenter.loadDailyPerfume()
        await presenter.loadDailyPerfume()
        if cancelsFirstLoad {
            firstLoad.cancel()
        }
        service.resumeRequests(with: [makeCandidate(id: 7, score: 0.8)])
        await fulfillment(of: [secondStarted], timeout: 2)

        XCTAssertEqual(service.requests.count, 2)
        XCTAssertNil(storage.loadState()?.currentPerfume)
        XCTAssertFalse(storage.loadState()?.shownPerfumeIDs.contains(7) ?? false)
        service.resumeRequests(with: [makeCandidate(id: 9, score: 0.8)])
        await firstLoad.value

        XCTAssertEqual(storage.loadState()?.dayKey, "2026-11-22")
        XCTAssertEqual(storage.loadState()?.currentPerfume?.id, 9)
        XCTAssertEqual(viewModel.state, .content(makeSummary(id: 9), .pending))
        XCTAssertEqual(service.requests.count, 2)
    }

    @MainActor
    func testReminderResolvePreservesEveryCurrentDayReactionWithoutRequest() async {
        for reaction in [DailyPerfumeReaction.pending, .saved, .dismissed] {
            var state = makeState()
            state.currentReaction = reaction
            let storage = makeStorage(state: state)
            let service = DailyPerfumeServiceMock(candidates: [])
            let viewModel = DailyPerfumeViewModel()
            let presenter = makePresenter(
                viewModel: viewModel,
                service: service,
                storage: storage,
                collectionService: DailyPerfumeCollectionServiceMock(stateStorage: storage)
            )

            await presenter.loadDailyPerfume()

            XCTAssertTrue(service.requests.isEmpty)
            XCTAssertEqual(viewModel.state, .content(makeSummary(id: 42), reaction))
            XCTAssertEqual(storage.loadState()?.currentPerfume, state.currentPerfume)
            XCTAssertEqual(storage.loadState()?.currentReaction, reaction)
            XCTAssertEqual(storage.loadState()?.shownPerfumeIDs, state.shownPerfumeIDs)
        }
    }

    @MainActor
    func testResolveRestoresCurrentDayPerfumeWithoutRequest() async {
        let storage = makeStorage(state: makeState())
        let service = DailyPerfumeServiceMock(candidates: [])
        let collectionService = DailyPerfumeCollectionServiceMock(stateStorage: storage)
        let viewModel = DailyPerfumeViewModel()
        let presenter = makePresenter(
            viewModel: viewModel,
            service: service,
            storage: storage,
            collectionService: collectionService
        )

        await presenter.loadDailyPerfume()

        XCTAssertEqual(service.requests.count, 0)
        XCTAssertEqual(viewModel.state, .content(makeSummary(id: 42), .pending))
    }

    @MainActor
    func testResolveOnNewDayPersistsSelectedPerfumeAsShown() async {
        var previousState = makeState()
        previousState.dayKey = "2026-09-04"
        previousState.currentPerfume = nil
        previousState.currentReaction = nil
        previousState.shownPerfumeIDs = []
        let storage = makeStorage(state: previousState)
        let service = DailyPerfumeServiceMock(
            candidates: [makeCandidate(id: 7, score: 0.8)]
        )
        let viewModel = DailyPerfumeViewModel()
        let presenter = makePresenter(
            viewModel: viewModel,
            service: service,
            storage: storage
        )

        await presenter.loadDailyPerfume()

        XCTAssertEqual(viewModel.state, .content(makeSummary(id: 7), .pending))
        XCTAssertEqual(storage.loadState()?.shownPerfumeIDs, [7])
        XCTAssertEqual(storage.loadState()?.lastShownBrand, "Brand 7")
        XCTAssertEqual(service.requests.first?.excludedPerfumeIDs, [8, 17])
    }

    @MainActor
    func testSaveCurrentPerfumeAddsOneCabinetSummaryWithoutRequestingReplacement() async {
        let storage = makeStorage(state: makeState())
        let service = DailyPerfumeServiceMock(candidates: [])
        let collectionService = DailyPerfumeCollectionServiceMock(stateStorage: storage)
        let viewModel = DailyPerfumeViewModel()
        let presenter = makePresenter(
            viewModel: viewModel,
            service: service,
            storage: storage,
            collectionService: collectionService
        )

        await presenter.loadDailyPerfume()
        presenter.saveCurrentPerfume()
        presenter.saveCurrentPerfume()

        XCTAssertEqual(viewModel.state, .content(makeSummary(id: 42), .saved))
        XCTAssertEqual(collectionService.state.savedPerfumes.map(\.id), [17, 42])
        XCTAssertEqual(service.requests.count, 0)
    }

    @MainActor
    func testDismissCurrentPerfumeAddsPermanentExclusionWithoutReplacement() async {
        let storage = makeStorage(state: makeState())
        let service = DailyPerfumeServiceMock(candidates: [])
        let collectionService = DailyPerfumeCollectionServiceMock(stateStorage: storage)
        let viewModel = DailyPerfumeViewModel()
        let presenter = makePresenter(
            viewModel: viewModel,
            service: service,
            storage: storage,
            collectionService: collectionService
        )

        await presenter.loadDailyPerfume()
        presenter.dismissCurrentPerfume()

        XCTAssertEqual(viewModel.state, .content(makeSummary(id: 42), .dismissed))
        XCTAssertEqual(collectionService.state.dislikedPerfumeIDs, [8, 42])
        XCTAssertEqual(service.requests.count, 0)
    }

    @MainActor
    func testResolveUsesAllStoredExclusionsForNewCandidateRequest() async {
        var previousState = makeState()
        previousState.dayKey = "2026-09-04"
        previousState.currentPerfume = nil
        previousState.currentReaction = nil
        previousState.shownPerfumeIDs = [42, 5]
        previousState.savedPerfumes = [makeSummary(id: 17), makeSummary(id: 9)]
        previousState.dislikedPerfumeIDs = [8, 11]
        let storage = makeStorage(state: previousState)
        let service = DailyPerfumeServiceMock(
            candidates: [makeCandidate(id: 7, score: 0.8)]
        )
        let viewModel = DailyPerfumeViewModel()
        let presenter = makePresenter(
            viewModel: viewModel,
            service: service,
            storage: storage
        )

        await presenter.loadDailyPerfume()

        XCTAssertEqual(service.requests.first?.excludedPerfumeIDs, [5, 8, 9, 11, 17, 42])
    }

    @MainActor
    func testResolveIgnoresSecondCallWhileCandidateRequestIsInProgress() async {
        var previousState = makeState()
        previousState.dayKey = "2026-09-04"
        previousState.currentPerfume = nil
        previousState.currentReaction = nil
        previousState.shownPerfumeIDs = []
        let storage = makeStorage(state: previousState)
        let service = DailyPerfumeServiceMock(
            candidates: [makeCandidate(id: 7, score: 0.8)],
            suspendsRequests: true
        )
        let firstRequestExpectation = expectation(description: "first candidate request")
        let unexpectedSecondRequestExpectation = expectation(
            description: "second candidate request"
        )
        unexpectedSecondRequestExpectation.isInverted = true
        service.onRequest = { requestCount in
            if requestCount == 1 {
                firstRequestExpectation.fulfill()
            } else {
                unexpectedSecondRequestExpectation.fulfill()
            }
        }
        let viewModel = DailyPerfumeViewModel()
        let presenter = makePresenter(
            viewModel: viewModel,
            service: service,
            storage: storage
        )

        let firstResolveTask = Task {
            await presenter.loadDailyPerfume()
        }
        await fulfillment(of: [firstRequestExpectation], timeout: 1)

        let secondResolveTask = Task {
            await presenter.loadDailyPerfume()
        }
        await fulfillment(of: [unexpectedSecondRequestExpectation], timeout: 0.1)

        XCTAssertEqual(service.requests.count, 1)

        service.resumeRequests()
        await firstResolveTask.value
        await secondResolveTask.value
    }

    @MainActor
    func testResolveRetriesWithSavedAndDislikedExclusionsAfterEmptyCandidates() async {
        var previousState = makeState()
        previousState.dayKey = "2026-09-04"
        previousState.currentPerfume = nil
        previousState.currentReaction = nil
        let storage = makeStorage(state: previousState)
        let service = DailyPerfumeServiceMock(
            responses: [
                .success([]),
                .success([makeCandidate(id: 7, score: 0.8)])
            ]
        )
        let viewModel = DailyPerfumeViewModel()
        let presenter = makePresenter(
            viewModel: viewModel,
            service: service,
            storage: storage
        )

        await presenter.loadDailyPerfume()

        XCTAssertEqual(service.requests.count, 2)
        XCTAssertEqual(service.requests[0].excludedPerfumeIDs, [8, 17, 42])
        XCTAssertEqual(service.requests[1].excludedPerfumeIDs, [8, 17])
        XCTAssertEqual(viewModel.state, .content(makeSummary(id: 7), .pending))
    }

    @MainActor
    func testResolveShowsExhaustedWhenCandidatesRemainEmptyAfterFallback() async {
        var previousState = makeState()
        previousState.dayKey = "2026-09-04"
        previousState.currentPerfume = nil
        previousState.currentReaction = nil
        let storage = makeStorage(state: previousState)
        let service = DailyPerfumeServiceMock(
            responses: [.success([]), .success([])]
        )
        let viewModel = DailyPerfumeViewModel()
        let presenter = makePresenter(
            viewModel: viewModel,
            service: service,
            storage: storage
        )

        await presenter.loadDailyPerfume()

        XCTAssertEqual(service.requests.count, 2)
        XCTAssertEqual(viewModel.state, .exhausted)
    }

    @MainActor
    func testResolveShowsFailedWhenFallbackRequestFails() async {
        var previousState = makeState()
        previousState.dayKey = "2026-09-04"
        previousState.currentPerfume = nil
        previousState.currentReaction = nil
        let storage = makeStorage(state: previousState)
        let service = DailyPerfumeServiceMock(
            responses: [.success([]), .failure(DailyPerfumeServiceMockError.requestFailed)]
        )
        let viewModel = DailyPerfumeViewModel()
        let presenter = makePresenter(
            viewModel: viewModel,
            service: service,
            storage: storage
        )

        await presenter.loadDailyPerfume()

        XCTAssertEqual(service.requests.count, 2)
        XCTAssertEqual(viewModel.state, .failed)
    }

    @MainActor
    func testWeightedSelectionUsesInjectedRandomValue() async {
        let firstCandidateSelectionService = DailyPerfumeSelectionServiceImpl(
            randomSource: DailyPerfumeRandomSourceMock(value: 0.5)
        )
        let secondCandidateSelectionService = DailyPerfumeSelectionServiceImpl(
            randomSource: DailyPerfumeRandomSourceMock(value: 0.9)
        )
        let candidates = [
            makeCandidate(id: 1, score: 0.9),
            makeCandidate(id: 2, score: 0.8)
        ]

        let firstCandidate = firstCandidateSelectionService.selectCandidate(from: candidates)
        let secondCandidate = secondCandidateSelectionService.selectCandidate(from: candidates)

        XCTAssertEqual(firstCandidate?.id, 1)
        XCTAssertEqual(secondCandidate?.id, 2)
    }
}

extension DailyPerfumePresenterTests {
    private func makePresenter(
        viewModel: DailyPerfumeViewModel,
        service: DailyPerfumeServiceMock,
        storage: ViewStateStorage<DailyPerfumeState>,
        collectionService: DailyPerfumeCollectionServiceMock? = nil,
        randomValue: Double = 0.5,
        dayKeyProvider: DailyPerfumeDayKeyProvider = DailyPerfumeDayKeyProviderMock(),
        profileService: ProfileService? = nil
    ) -> DailyPerfumePresenterImpl {
        DailyPerfumePresenterImpl(
            viewModel: viewModel,
            router: DailyPerfumeRouterMock(),
            service: service,
            profileService: profileService ?? DailyPerfumeProfileServiceMock(profile: makeProfile()),
            stateStorage: storage,
            collectionService: collectionService ?? DailyPerfumeCollectionServiceMock(stateStorage: storage),
            dayKeyProvider: dayKeyProvider,
            selectionService: DailyPerfumeSelectionServiceImpl(
                randomSource: DailyPerfumeRandomSourceMock(value: randomValue)
            )
        )
    }

    private func makeStorage(
        state: DailyPerfumeState? = nil
    ) -> ViewStateStorage<DailyPerfumeState> {
        let storage = ViewStateStorage<DailyPerfumeState>(
            userDefaults: UserDefaults(suiteName: "tests.cards.\(UUID().uuidString)")!,
            storableKey: "tests.dailyPerfume.\(UUID().uuidString)"
        )
        if let state {
            storage.saveState(state)
        }
        return storage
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
        .withProfileCalculation(
            ProfileCalculation(
                natalChart: NatalChart(
                    sun: ZodiacPlacement(sign: .aquarius, longitude: 0),
                    moon: ZodiacPlacement(sign: .aquarius, longitude: 0),
                    ascendant: ZodiacPlacement(sign: .aquarius, longitude: 0)
                ),
                elementBalance: ElementBalance(fire: 0, earth: 0, air: 100, water: 0)
            )
        )
    }

    private func makeState() -> DailyPerfumeState {
        DailyPerfumeState(
            profileCalculationCacheKey: makeProfile().profileCalculationCacheKey,
            dayKey: "2026-09-05",
            currentPerfume: makeSummary(id: 42),
            currentReaction: .pending,
            shownPerfumeIDs: [42],
            savedPerfumes: [makeSummary(id: 17)],
            dislikedPerfumeIDs: [8],
            lastShownBrand: "Brand 42"
        )
    }

    private func makeSummary(id: Int) -> Perfume {
        Perfume(
            id: id,
            name: "Perfume \(id)",
            brand: "Brand \(id)"
        )
    }

    private func makeCandidate(id: Int, score: Double) -> PerfumeCandidate {
        PerfumeCandidate(perfume: Perfume(id: id, name: "Perfume \(id)", brand: "Brand \(id)"), natalScore: score)
    }
}

private final class DailyPerfumeRouterMock: DailyPerfumeRouter {
    @MainActor
    func showPerfumeDetailsScreen(perfume: Perfume) { }
}

private final class DailyPerfumeProfileServiceMock: ProfileService {
    var profile: Profile?

    init(profile: Profile?) {
        self.profile = profile
    }

    func saveProfile(_ profile: Profile) { }

    func replaceProfile(_ profile: Profile) async { }

    func loadProfile() async -> Profile? {
        profile
    }

    func deleteProfile(_ profile: Profile) async { }
}

private enum DailyPerfumeServiceMockError: Error {
    case requestFailed
}

private final class DailyPerfumeServiceMock: DailyPerfumeService {
    struct Request: Equatable {
        let calculation: ProfileCalculation
        let excludedPerfumeIDs: [Int]
        let lastShownBrand: String?
        let limit: Int
    }

    var requests: [Request] = []
    var onRequest: ((Int) -> Void)?
    let candidates: [PerfumeCandidate]
    private var responses: [Result<[PerfumeCandidate], Error>]
    private let suspendsRequests: Bool
    private var continuations: [CheckedContinuation<[PerfumeCandidate], Error>] = []

    init(
        candidates: [PerfumeCandidate],
        suspendsRequests: Bool = false
    ) {
        self.candidates = candidates
        responses = [.success(candidates)]
        self.suspendsRequests = suspendsRequests
    }

    init(responses: [Result<[PerfumeCandidate], Error>]) {
        candidates = []
        self.responses = responses
        suspendsRequests = false
    }

    func fetchCandidates(
        calculation: ProfileCalculation,
        excludedPerfumeIDs: [Int],
        lastShownBrand: String?,
        limit: Int
    ) async throws -> [PerfumeCandidate] {
        requests.append(
            Request(
                calculation: calculation,
                excludedPerfumeIDs: excludedPerfumeIDs,
                lastShownBrand: lastShownBrand,
                limit: limit
            )
        )
        if suspendsRequests {
            let result = try await withCheckedThrowingContinuation { continuation in
                continuations.append(continuation)
                onRequest?(requests.count)
            }
            try Task.checkCancellation()
            return result
        }

        onRequest?(requests.count)
        let response = responses.isEmpty ? .success(candidates) : responses.removeFirst()
        switch response {
        case let .success(candidates):
            return candidates
        case let .failure(error):
            throw error
        }
    }

    func resumeRequests(with result: [PerfumeCandidate]? = nil) {
        let pending = continuations
        continuations = []
        pending.forEach { continuation in
            continuation.resume(returning: result ?? candidates)
        }
    }

    func failRequests(with error: Error) {
        let pending = continuations
        continuations = []
        pending.forEach { $0.resume(throwing: error) }
    }
}

private final class DailyPerfumeCollectionServiceMock: PerfumeCollectionService {
    private let stateStorage: ViewStateStorage<DailyPerfumeState>
    private(set) var state: PerfumeCollectionState

    init(stateStorage: ViewStateStorage<DailyPerfumeState>) {
        self.stateStorage = stateStorage
        let dailyState = stateStorage.loadState()
        state = PerfumeCollectionState(
            savedPerfumes: dailyState?.savedPerfumes ?? [],
            dislikedPerfumeIDs: dailyState?.dislikedPerfumeIDs ?? []
        )
    }

    func loadState() -> PerfumeCollectionState {
        state
    }

    func save(_ perfume: Perfume) {
        guard !state.savedPerfumes.contains(where: { $0.id == perfume.id }) else {
            return
        }
        state.savedPerfumes.append(perfume)
        state.entries.append(PerfumeCollectionEntry(perfumeID: perfume.id))
    }

    func removeSavedPerfume(id: Int) { }

    func dislikePerfume(id: Int) {
        guard !state.dislikedPerfumeIDs.contains(id) else {
            return
        }
        state.dislikedPerfumeIDs.append(id)
    }

    func clearState() { }
}

private final class DailyPerfumeDayKeyProviderMock: DailyPerfumeDayKeyProvider {
    var dayKey: String

    init(dayKey: String = "2026-09-05") {
        self.dayKey = dayKey
    }

    func todayKey() -> String { dayKey }
}

private final class DailyPerfumeRandomSourceMock: DailyPerfumeRandomSource {
    let value: Double

    init(value: Double) {
        self.value = value
    }

    func nextUnitInterval() -> Double { value }
}
