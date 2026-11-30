import Foundation

protocol RecommendedPerfumePresenter {
    func resolve() async
    func retry() async
    @MainActor func perfumeTapped(_ perfume: Perfume)
    @MainActor func savePerfume(_ perfume: Perfume)
}

final class RecommendedPerfumePresenterImpl {
    private static let visibleCount = 10
    private static let candidateLimit = 20
    private let viewModel: RecommendedPerfumeViewModel
    private let service: RecommendedPerfumeService
    private let profileService: ProfileService
    private let collectionService: PerfumeCollectionService
    private let topStorage: PersonalPerfumeTopStorage
    private let stateStorage: ViewStateStorage<RecommendedPerfumeState>
    private let router: RecommendedPerfumeRouter

    init(
        viewModel: RecommendedPerfumeViewModel,
        service: RecommendedPerfumeService,
        profileService: ProfileService,
        collectionService: PerfumeCollectionService,
        topStorage: PersonalPerfumeTopStorage,
        stateStorage: ViewStateStorage<RecommendedPerfumeState>,
        router: RecommendedPerfumeRouter
    ) {
        self.viewModel = viewModel
        self.service = service
        self.profileService = profileService
        self.collectionService = collectionService
        self.topStorage = topStorage
        self.stateStorage = stateStorage
        self.router = router
    }
}

extension RecommendedPerfumePresenterImpl: RecommendedPerfumePresenter {
    func resolve() async {
        guard await beginResolving() else {
            return
        }
        defer {
            finishResolving()
        }

        guard let profile = await profileService.fetchProfile(), let calculation = profile.cachedProfileCalculation else {
            await setState(.missingProfile)
            return
        }
        let topIDs = topStorage.loadPerfumeIDs()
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
                    RecommendedPerfumeState(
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
            let responses = try await service.requestCandidates(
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
                await scheduleRefreshAfterResolving()
                return
            }

            let cards = Self.cardsByID(fallbackPerfumes + fallbackReserve + candidates)
            let allIDs = fallbackPerfumeIDs + fallbackReserveIDs + additions.map(\.id)
            let perfumeIDs = Array(allIDs.prefix(Self.visibleCount))
            let reserveIDs = Array(allIDs.dropFirst(Self.visibleCount))
            let perfumes = perfumeIDs.compactMap { cards[$0] }
            let reserve = reserveIDs.compactMap { cards[$0] }
            stateStorage.saveState(
                RecommendedPerfumeState(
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
                await scheduleRefreshAfterResolving()
                return
            }

            if fallbackPerfumes.isEmpty {
                await setState(.failed)
            } else {
                await show(fallbackPerfumes)
            }
        }
    }

    func retry() async {
        await resolve()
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
            scheduleRefreshAfterResolvingIfNeeded()
            return
        }
        state.perfumes.removeAll { $0.id == perfume.id }
        if let replacement = state.reservePerfumes.first {
            state.perfumes.append(replacement)
            state.reservePerfumes.removeFirst()
        }
        stateStorage.saveState(state)
        viewModel.state = state.perfumes.isEmpty ? .empty : .content(state.perfumes)
        scheduleRefreshAfterResolvingIfNeeded()
    }
}

extension RecommendedPerfumePresenterImpl {
    private static func cardsByID(_ perfumes: [Perfume]) -> [Int: Perfume] {
        Dictionary(perfumes.map { ($0.id, $0) }) { _, latest in latest }
    }

    private func show(_ perfumes: [Perfume]) async {
        await setState(perfumes.isEmpty ? .empty : .content(perfumes))
    }

    private func setState(_ state: RecommendedPerfumeViewState) async {
        await MainActor.run { viewModel.state = state }
    }

    private func beginResolving() async -> Bool {
        await MainActor.run {
            guard !viewModel.isResolving else {
                return false
            }

            viewModel.isResolving = true

            if case .content = viewModel.state {
                return true
            }

            viewModel.state = .loading
            return true
        }
    }

    private func finishResolving() {
        Task { @MainActor [weak self] in
            guard let self else {
                return
            }

            viewModel.isResolving = false

            guard viewModel.shouldRefreshAfterResolving else {
                return
            }

            viewModel.shouldRefreshAfterResolving = false
            await resolve()
        }
    }

    private func isRequestStateCurrent(
        stateBeforeRequest: RecommendedPerfumeState?,
        collection: PerfumeCollectionState,
        topPerfumeIDs: [Int]
    ) -> Bool {
        stateStorage.loadState() == stateBeforeRequest &&
            collectionService.loadState() == collection &&
            topStorage.loadPerfumeIDs() == topPerfumeIDs
    }

    private func scheduleRefreshAfterResolving() async {
        await MainActor.run {
            viewModel.shouldRefreshAfterResolving = true
        }
    }

    @MainActor
    private func scheduleRefreshAfterResolvingIfNeeded() {
        guard viewModel.isResolving else {
            return
        }

        viewModel.shouldRefreshAfterResolving = true
    }

    private static func currentWeekKey(todayDate: Date) -> String {
        let calendar = Calendar(identifier: .iso8601)
        let parts = calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: todayDate)
        return "\(parts.yearForWeekOfYear ?? 0)-\(parts.weekOfYear ?? 0)"
    }
}
