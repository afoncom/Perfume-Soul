//
//  SimilarPerfumeSelectionPresenter.swift
//  PerfumeSoul
//
//  Created by afon.com on 16.03.2026.
//  Copyright © 2026 afon.com. All rights reserved.
//

import Foundation

protocol SimilarPerfumeSelectionPresenter {
    func searchTextChanged(_ searchText: String, for field: SimilarPerfumeSelectionField) async
    func searchResultTapped(_ perfume: Perfume, for field: SimilarPerfumeSelectionField)
    func cancelSearch()
    func removePerfume(for field: SimilarPerfumeSelectionField)
    func findSimilarPerfumesTapped()
}

final class SimilarPerfumeSelectionPresenterImpl {
    private let viewModel: SimilarPerfumeSelectionViewModel
    private let router: SimilarPerfumeSelectionRouter
    private let perfumeSearchService: PerfumeSearchService
    private let pageSize = 10
    private var searchTask: Task<Void, Never>?
    private var activeSearchRequestID = UUID()

    init(
        viewModel: SimilarPerfumeSelectionViewModel,
        router: SimilarPerfumeSelectionRouter,
        perfumeSearchService: PerfumeSearchService
    ) {
        self.viewModel = viewModel
        self.router = router
        self.perfumeSearchService = perfumeSearchService
    }
}

extension SimilarPerfumeSelectionPresenterImpl: SimilarPerfumeSelectionPresenter {
    @MainActor func searchTextChanged(_ searchText: String, for field: SimilarPerfumeSelectionField) async {
        cancelSearch()

        guard !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return
        }

        viewModel.isSearching = true
        searchTask = Task { [weak self] in
            do {
                try await Task.sleep(for: .milliseconds(350))
            } catch {
                return
            }

            guard !Task.isCancelled else {
                return
            }
            await self?.loadSearchResults(searchText: searchText)
        }
    }

    @MainActor func searchResultTapped(_ perfume: Perfume, for field: SimilarPerfumeSelectionField) {
        cancelSearch()
        switch field {
        case .first:
            viewModel.firstSearchText = PerfumeNameFormatter.nameWithBrand(perfume)
            viewModel.firstSelectedPerfume = perfume
        case .second:
            viewModel.secondSearchText = PerfumeNameFormatter.nameWithBrand(perfume)
            viewModel.secondSelectedPerfume = perfume
        case .third:
            viewModel.thirdSearchText = PerfumeNameFormatter.nameWithBrand(perfume)
            viewModel.thirdSelectedPerfume = perfume
        }

        viewModel.searchResults = []
        viewModel.searchErrorMessage = nil
    }

    @MainActor func cancelSearch() {
        searchTask?.cancel()
        activeSearchRequestID = UUID()
        viewModel.searchResults = []
        viewModel.isSearching = false
        viewModel.searchErrorMessage = nil
    }

    @MainActor func removePerfume(for field: SimilarPerfumeSelectionField) {
        switch field {
        case .first:
            viewModel.firstSearchText = ""
            viewModel.firstSelectedPerfume = nil
        case .second:
            viewModel.secondSearchText = viewModel.thirdSearchText
            viewModel.secondSelectedPerfume = viewModel.thirdSelectedPerfume
            viewModel.thirdSearchText = ""
            viewModel.thirdSelectedPerfume = nil
        case .third:
            viewModel.thirdSearchText = ""
            viewModel.thirdSelectedPerfume = nil
        }
    }

    @MainActor func findSimilarPerfumesTapped() {
        guard viewModel.firstSelectedPerfume != nil else {
            showValidationMessage(L10n.Discover.FindSimilar.firstPerfumeValidationMessage)
            return
        }

        guard viewModel.hasValidOptionalSelections else {
            showValidationMessage(L10n.Discover.FindSimilar.selectionValidationMessage)
            return
        }

        let perfumeIDs = viewModel.selectedPerfumes.map(\.id)
        guard Set(perfumeIDs).count == perfumeIDs.count else {
            showValidationMessage(L10n.Discover.FindSimilar.samePerfumesValidationMessage)
            return
        }

        router.showSimilarPerfumesScreen(selectedPerfumes: viewModel.selectedPerfumes)
    }
}

extension SimilarPerfumeSelectionPresenterImpl {
    @MainActor private func loadSearchResults(searchText: String) async {
        let trimmedSearchText = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        let requestID = UUID()
        activeSearchRequestID = requestID

        viewModel.isSearching = true
        viewModel.searchErrorMessage = nil

        do {
            let result = try await perfumeSearchService.searchPerfumes(
                searchText: trimmedSearchText,
                offset: 0,
                limit: pageSize
            )

            guard requestID == activeSearchRequestID else {
                return
            }

            viewModel.searchResults = result.items
            viewModel.isSearching = false
            viewModel.searchErrorMessage = nil

            if result.items.isEmpty {
                do {
                    try await Task.sleep(for: .seconds(2))
                } catch {
                    return
                }
                guard requestID == activeSearchRequestID else {
                    return
                }
                await perfumeSearchService.recordUnfoundSearch(
                    query: trimmedSearchText,
                    context: .similarFinder
                )
            }
        } catch {
            guard requestID == activeSearchRequestID else {
                return
            }

            viewModel.searchResults = []
            viewModel.isSearching = false
            viewModel.searchErrorMessage = L10n.Common.Error.message
        }
    }

    @MainActor private func showValidationMessage(_ message: String) {
        viewModel.validationMessage = message
        viewModel.isShowingValidationAlert = true
    }
}
