import Foundation

protocol WeeklyRecommendationsPresenter {
    func loadWeeklyRecommendations() async
    func retryTapped() async
    @MainActor func perfumeTapped(_ perfume: Perfume)
    @MainActor func savePerfume(_ perfume: Perfume)
}

final class WeeklyRecommendationsPresenterImpl {
    private static let visibleCount = 10
    private static let candidateLimit = 20
    private let viewModel: WeeklyRecommendationsViewModel
    private let service: WeeklyRecommendationsService
    private let profileService: ProfileService
    private let collectionService: PerfumeCollectionService
    private let personalRecommendationIDsStorage: PersonalRecommendationIDsStorage
    private let stateStorage: ViewStateStorage<WeeklyRecommendationsState>
    private let router: WeeklyRecommendationsRouter

    init(
        viewModel: WeeklyRecommendationsViewModel,
        service: WeeklyRecommendationsService,
        profileService: ProfileService,
        collectionService: PerfumeCollectionService,
        personalRecommendationIDsStorage: PersonalRecommendationIDsStorage,
        stateStorage: ViewStateStorage<WeeklyRecommendationsState>,
        router: WeeklyRecommendationsRouter
    ) {
        self.viewModel = viewModel
        self.service = service
        self.profileService = profileService
        self.collectionService = collectionService
        self.personalRecommendationIDsStorage = personalRecommendationIDsStorage
        self.stateStorage = stateStorage
        self.router = router
    }
}

extension WeeklyRecommendationsPresenterImpl: WeeklyRecommendationsPresenter {
    func loadWeeklyRecommendations() async {
        guard await beginLoading() else {
            return
        }
        defer {
            finishLoading()
        }

        guard let profile = await profileService.loadProfile(), let calculation = profile.cachedProfileCalculation else {
            await setState(.missingProfile)
            return
        }
        let topIDs = personalRecommendationIDsStorage.loadPerfumeIDs()
        let collection = collectionService.loadState()
        let exclusions = Set(topIDs + collection.entries.map(\.perfumeID) + collection.dislikedPerfumeIDs)
        let excludedPerfumeIDs = exclusions.sorted()
        let weekKey = Self.currentWeekKey(todayDate: viewModel.todayDate)

        let storedState = stateStorage.loadState()
        var fallbackPerfumes: [Perfume] = []
        var fallbackPerfumeIDs: [Int] = []
        var fallbackReserve: [Perfume] = []
        var fallbackReserveIDs: [Int] = []

        if let state = storedState,
            state.profileCalculationCacheKey == profile.profileCalculationCacheKey,
            state.topPerfumeIDs == topIDs,
            state.weekKey == weekKey {
            let cards = Self.cardsByID(state.perfumes + state.reservePerfumes)
            let validIDs = state.perfumeIDs.filter { !exclusions.contains($0) }
            let validReserveIDs = state.reservePerfumeIDs.filter { id in
                !exclusions.contains(id) && !validIDs.contains(id)
            }
            let replacementCount = max(0, Self.visibleCount - validIDs.count)
            let replacements = Array(validReserveIDs.prefix(replacementCount))
            let perfumeIDs = validIDs + replacements
            let reserveIDs = Array(validReserveIDs.dropFirst(replacements.count))
            let perfumes = perfumeIDs.compactMap { cards[$0] }
            let reserve = reserveIDs.compactMap { cards[$0] }

            if perfumeIDs != state.perfumeIDs || reserveIDs != state.reservePerfumeIDs {
                stateStorage.saveState(
                    WeeklyRecommendationsState(
                        perfumes: perfumes,
                        reservePerfumes: reserve,
                        topPerfumeIDs: topIDs,
                        profileCalculationCacheKey: profile.profileCalculationCacheKey,
                        weekKey: weekKey,
                        resolvedExcludedPerfumeIDs: state.resolvedExcludedPerfumeIDs,
                        perfumeIDs: perfumeIDs,
                        reservePerfumeIDs: reserveIDs
                    )
                )
            }

            if perfumeIDs.count == Self.visibleCount {
                await show(perfumes)
                return
            }

            fallbackPerfumes = perfumes
            fallbackPerfumeIDs = perfumeIDs
            fallbackReserve = reserve
            fallbackReserveIDs = reserveIDs

            if state.resolvedExcludedPerfumeIDs == excludedPerfumeIDs {
                await show(fallbackPerfumes)
                return
            }
        } else if let state = storedState,
            state.profileCalculationCacheKey == profile.profileCalculationCacheKey,
            state.topPerfumeIDs == topIDs {
            fallbackPerfumes = Array(
                state.perfumes
                    .filter { !exclusions.contains($0.id) }
                    .prefix(8)
            )
            fallbackPerfumeIDs = fallbackPerfumes.map(\.id)
        }

        let stateBeforeRequest = stateStorage.loadState()

        do {
            let responses = try await service.fetchCandidates(
                calculation: calculation,
                excludedPerfumeIDs: excludedPerfumeIDs,
                limit: Self.candidateLimit
            )
            let candidates = responses.map(\.perfume)
            let retainedIDs = Set(fallbackPerfumeIDs + fallbackReserveIDs)
            let additions = candidates.filter { candidate in
                !exclusions.contains(candidate.id) && !retainedIDs.contains(candidate.id)
            }

            guard isRequestStateCurrent(
                stateBeforeRequest: stateBeforeRequest,
                collection: collection,
                topPerfumeIDs: topIDs
            ) else {
                await scheduleRefreshAfterLoading()
                return
            }

            let cards = Self.cardsByID(fallbackPerfumes + fallbackReserve + candidates)
            let allIDs = fallbackPerfumeIDs + fallbackReserveIDs + additions.map(\.id)
            let perfumeIDs = Array(allIDs.prefix(Self.visibleCount))
            let reserveIDs = Array(allIDs.dropFirst(Self.visibleCount))
            let perfumes = perfumeIDs.compactMap { cards[$0] }
            let reserve = reserveIDs.compactMap { cards[$0] }
            stateStorage.saveState(
                WeeklyRecommendationsState(
                    perfumes: perfumes,
                    reservePerfumes: reserve,
                    topPerfumeIDs: topIDs,
                    profileCalculationCacheKey: profile.profileCalculationCacheKey,
                    weekKey: weekKey,
                    resolvedExcludedPerfumeIDs: excludedPerfumeIDs,
                    perfumeIDs: perfumeIDs,
                    reservePerfumeIDs: reserveIDs
                )
            )
            await show(perfumes)
        } catch {
            guard isRequestStateCurrent(
                stateBeforeRequest: stateBeforeRequest,
                collection: collection,
                topPerfumeIDs: topIDs
            ) else {
                await scheduleRefreshAfterLoading()
                return
            }

            if fallbackPerfumes.isEmpty {
                await setState(.failed)
            } else {
                await show(fallbackPerfumes)
            }
        }
    }

    func retryTapped() async {
        await loadWeeklyRecommendations()
    }

    @MainActor func perfumeTapped(_ perfume: Perfume) {
        router.showPerfumeDetailsScreen(perfume: perfume)
    }

    @MainActor func savePerfume(_ perfume: Perfume) {
        collectionService.save(perfume)
        guard var state = stateStorage.loadState() else {
            if case var .content(perfumes) = viewModel.state {
                perfumes.removeAll { $0.id == perfume.id }
                viewModel.state = perfumes.isEmpty ? .empty : .content(perfumes)
            }
            scheduleRefreshAfterLoadingIfNeeded()
            return
        }
        state.perfumes.removeAll { $0.id == perfume.id }
        if let replacement = state.reservePerfumes.first {
            state.perfumes.append(replacement)
            state.reservePerfumes.removeFirst()
        }
        stateStorage.saveState(state)
        viewModel.state = state.perfumes.isEmpty ? .empty : .content(state.perfumes)
        scheduleRefreshAfterLoadingIfNeeded()
    }
}

extension WeeklyRecommendationsPresenterImpl {
    private static func cardsByID(_ perfumes: [Perfume]) -> [Int: Perfume] {
        Dictionary(perfumes.map { ($0.id, $0) }) { _, latest in latest }
    }

    private func show(_ perfumes: [Perfume]) async {
        await setState(perfumes.isEmpty ? .empty : .content(perfumes))
    }

    private func setState(_ state: WeeklyRecommendationsViewState) async {
        await MainActor.run { viewModel.state = state }
    }

    private func beginLoading() async -> Bool {
        await MainActor.run {
            guard !viewModel.isLoading else {
                return false
            }

            viewModel.isLoading = true

            if case .content = viewModel.state {
                return true
            }

            viewModel.state = .loading
            return true
        }
    }

    private func finishLoading() {
        Task { @MainActor [weak self] in
            guard let self else {
                return
            }

            viewModel.isLoading = false

            guard viewModel.shouldRefreshAfterLoading else {
                return
            }

            viewModel.shouldRefreshAfterLoading = false
            await loadWeeklyRecommendations()
        }
    }

    private func isRequestStateCurrent(
        stateBeforeRequest: WeeklyRecommendationsState?,
        collection: PerfumeCollectionState,
        topPerfumeIDs: [Int]
    ) -> Bool {
        stateStorage.loadState() == stateBeforeRequest &&
            collectionService.loadState() == collection &&
            personalRecommendationIDsStorage.loadPerfumeIDs() == topPerfumeIDs
    }

    private func scheduleRefreshAfterLoading() async {
        await MainActor.run {
            viewModel.shouldRefreshAfterLoading = true
        }
    }

    @MainActor
    private func scheduleRefreshAfterLoadingIfNeeded() {
        guard viewModel.isLoading else {
            return
        }

        viewModel.shouldRefreshAfterLoading = true
    }

    private static func currentWeekKey(todayDate: Date) -> String {
        let calendar = Calendar(identifier: .iso8601)
        let parts = calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: todayDate)
        return "\(parts.yearForWeekOfYear ?? 0)-\(parts.weekOfYear ?? 0)"
    }
}
