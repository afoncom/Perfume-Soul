//
//  DailyPerfumePresenter.swift
//  PerfumeSoul
//
//  Created by afon.com on 05.09.2026.
//  Copyright © 2026 afon.com. All rights reserved.
//

import Foundation

protocol DailyPerfumePresenter {
    func loadDailyPerfume() async
    @MainActor
    func notificationOpened()
    @MainActor
    func saveCurrentPerfume()
    @MainActor
    func dismissCurrentPerfume()
    func retryTapped() async
    @MainActor
    func perfumeTapped(_ perfume: Perfume)
}

final class DailyPerfumePresenterImpl {
    private static let candidateLimit = 20
    @MainActor private var hasPendingReload = false
    @MainActor private var loadTask: Task<Void, Never>?

    private let viewModel: DailyPerfumeViewModel
    private let router: DailyPerfumeRouter
    private let service: DailyPerfumeService
    private let profileService: ProfileService
    private let stateStorage: ViewStateStorage<DailyPerfumeState>
    private let collectionService: PerfumeCollectionService
    private let dayKeyProvider: DailyPerfumeDayKeyProvider
    private let selectionService: DailyPerfumeSelectionService

    init(
        viewModel: DailyPerfumeViewModel,
        router: DailyPerfumeRouter,
        service: DailyPerfumeService,
        profileService: ProfileService,
        stateStorage: ViewStateStorage<DailyPerfumeState>,
        collectionService: PerfumeCollectionService,
        dayKeyProvider: DailyPerfumeDayKeyProvider,
        selectionService: DailyPerfumeSelectionService
    ) {
        self.viewModel = viewModel
        self.router = router
        self.service = service
        self.profileService = profileService
        self.stateStorage = stateStorage
        self.collectionService = collectionService
        self.dayKeyProvider = dayKeyProvider
        self.selectionService = selectionService
    }
}

extension DailyPerfumePresenterImpl: DailyPerfumePresenter {
    @MainActor
    func notificationOpened() {
        viewModel.refreshID += 1
    }

    @MainActor
    func loadDailyPerfume() async {
        guard loadTask == nil else {
            hasPendingReload = true
            return
        }
        viewModel.isLoading = true
        let task = Task { @MainActor in
            defer {
                viewModel.isLoading = false
                loadTask = nil
            }
            repeat {
                hasPendingReload = false
                await loadCurrentDayPerfume()
            } while hasPendingReload
        }
        loadTask = task
        await task.value
    }

    @MainActor
    func saveCurrentPerfume() {
        mutateCurrentPerfume(
            { _, perfume in
                self.collectionService.save(perfume, source: "dailyPerfume")
            },
            reaction: .saved
        )
    }

    @MainActor
    func dismissCurrentPerfume() {
        mutateCurrentPerfume(
            { _, perfume in
                self.collectionService.dislikePerfume(id: perfume.id)
            },
            reaction: .dismissed
        )
    }

    func retryTapped() async {
        await loadDailyPerfume()
    }

    @MainActor
    func perfumeTapped(_ perfume: Perfume) {
        router.showPerfumeDetailsScreen(
            perfume: perfume
        )
    }
}

extension DailyPerfumePresenterImpl {
    @MainActor
    private func loadCurrentDayPerfume() async {
        setState(.loading)

        let profile = await profileService.loadProfile()

        guard
            let profile,
            let profileCalculation = profile.cachedProfileCalculation
        else {
            setState(.missingProfile)
            return
        }

        let dayKey = dayKeyProvider.todayKey()
        var state = preparedState(
            storedState: stateStorage.loadState(),
            profileCalculationCacheKey: profile.profileCalculationCacheKey,
            dayKey: dayKey
        )

        if let currentPerfume = state.currentPerfume,
            let reaction = state.currentReaction {
            setState(.content(currentPerfume, reaction))
            return
        }

        do {
            var candidates = try await fetchCandidates(
                profileCalculation: profileCalculation,
                state: state
            )
            guard await shouldApplyResult(for: dayKey, profile: profile) else {
                return
            }

            if candidates.isEmpty, !state.shownPerfumeIDs.isEmpty {
                state.shownPerfumeIDs = []
                candidates = try await fetchCandidates(
                    profileCalculation: profileCalculation,
                    state: state
                )
                guard await shouldApplyResult(for: dayKey, profile: profile) else {
                    return
                }
            }

            guard let candidate = selectionService.selectCandidate(from: candidates) else {
                stateStorage.saveState(state)
                setState(.exhausted)
                return
            }

            let perfume = candidate.perfume
            state.currentPerfume = perfume
            state.currentReaction = .pending
            appendUnique(perfume.id, to: &state.shownPerfumeIDs)
            state.lastShownBrand = perfume.brand
            stateStorage.saveState(state)

            setState(.content(perfume, .pending))
        } catch {
            guard await shouldApplyResult(for: dayKey, profile: profile) else {
                return
            }
            let isCancellation = error is CancellationError || (error as? URLError)?.code == .cancelled
            if isCancellation, hasPendingReload {
                return
            }
            setState(.failed)
        }
    }

    @MainActor
    private func shouldApplyResult(for dayKey: String, profile: Profile) async -> Bool {
        guard let currentProfile = await profileService.loadProfile() else {
            setState(.missingProfile)
            return false
        }
        guard currentProfile == profile else {
            hasPendingReload = true
            return false
        }
        guard dayKey == dayKeyProvider.todayKey() else {
            hasPendingReload = true
            return false
        }
        return true
    }

    private func preparedState(
        storedState: DailyPerfumeState?,
        profileCalculationCacheKey: String?,
        dayKey: String
    ) -> DailyPerfumeState {
        guard var storedState else {
            return DailyPerfumeState(
                profileCalculationCacheKey: profileCalculationCacheKey,
                dayKey: dayKey,
                currentPerfume: nil,
                currentReaction: nil,
                shownPerfumeIDs: [],
                savedPerfumes: [],
                dislikedPerfumeIDs: [],
                lastShownBrand: nil
            )
        }

        guard storedState.profileCalculationCacheKey == profileCalculationCacheKey else {
            storedState.profileCalculationCacheKey = profileCalculationCacheKey
            storedState.dayKey = dayKey
            storedState.currentPerfume = nil
            storedState.currentReaction = nil
            storedState.lastShownBrand = nil
            return storedState
        }

        guard storedState.dayKey != dayKey else {
            return storedState
        }

        storedState.dayKey = dayKey
        storedState.currentPerfume = nil
        storedState.currentReaction = nil
        return storedState
    }

    private func fetchCandidates(
        profileCalculation: ProfileCalculation,
        state: DailyPerfumeState
    ) async throws -> [PerfumeCandidate] {
        try await service.fetchCandidates(
            calculation: profileCalculation,
            excludedPerfumeIDs: excludedPerfumeIDs(from: state),
            lastShownBrand: state.lastShownBrand,
            limit: Self.candidateLimit
        )
    }

    private func excludedPerfumeIDs(from state: DailyPerfumeState) -> [Int] {
        let collectionState = collectionService.loadState()
        return Set(
            state.shownPerfumeIDs
                + collectionState.savedPerfumes.map(\.id)
                + collectionState.dislikedPerfumeIDs
        )
            .sorted()
    }

    @MainActor
    private func mutateCurrentPerfume(
        _ mutation: (inout DailyPerfumeState, Perfume) -> Void,
        reaction: DailyPerfumeReaction
    ) {
        guard
            var state = stateStorage.loadState(),
            let currentPerfume = state.currentPerfume,
            state.currentReaction == .pending
        else {
            return
        }

        mutation(&state, currentPerfume)
        state.currentReaction = reaction
        stateStorage.saveState(state)

        viewModel.state = .content(currentPerfume, reaction)
    }

    private func appendUnique(_ perfumeID: Int, to perfumeIDs: inout [Int]) {
        guard !perfumeIDs.contains(perfumeID) else {
            return
        }

        perfumeIDs.append(perfumeID)
    }

    @MainActor
    private func setState(_ state: DailyPerfumeViewState) {
        viewModel.state = state
    }
}
