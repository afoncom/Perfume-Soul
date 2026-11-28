//
//  SimilarPerfumesPresenter.swift
//  PerfumeSoul
//
//  Created by afon.com on 10.05.2026.
//  Copyright © 2026 afon.com. All rights reserved.
//

protocol SimilarPerfumesPresenter {
    func onAppear() async
    @MainActor
    func recommendationTapped(_ perfume: SimilarPerfumeRecommendation)
}

final class SimilarPerfumesPresenterImpl {
    private let viewModel: SimilarPerfumesViewModel
    private let router: SimilarPerfumesRouter
    private let perfumeRecommendationService: SimilarPerfumesService
    
    init(
        viewModel: SimilarPerfumesViewModel,
        router: SimilarPerfumesRouter,
        perfumeRecommendationService: SimilarPerfumesService
    ) {
        self.viewModel = viewModel
        self.router = router
        self.perfumeRecommendationService = perfumeRecommendationService
    }
}

extension SimilarPerfumesPresenterImpl: SimilarPerfumesPresenter {
    func onAppear() async {
        let shouldLoad = await MainActor.run {
            guard !viewModel.hasLoadedRecommendations, !viewModel.isLoading else {
                return false
            }

            viewModel.isLoading = true
            viewModel.errorMessage = nil
            return true
        }
        guard shouldLoad else {
            return
        }

        do {
            let perfumeRecommendations = try await perfumeRecommendationService.fetchSimilarPerfumes(
                perfumeIDs: viewModel.selectedPerfumes.map(\.id)
            )

            await MainActor.run {
                viewModel.perfumeRecommendations = perfumeRecommendations
                viewModel.hasLoadedRecommendations = true
                viewModel.isLoading = false
                viewModel.errorMessage = nil
            }
        } catch {
            await MainActor.run {
                viewModel.perfumeRecommendations = []
                viewModel.isLoading = false
                viewModel.errorMessage = L10n.Common.Error.message
            }
        }
    }

    @MainActor func recommendationTapped(_ perfume: SimilarPerfumeRecommendation) {
        router.showPerfumeDetailsScreen(perfume: perfume.perfume)
    }
}
