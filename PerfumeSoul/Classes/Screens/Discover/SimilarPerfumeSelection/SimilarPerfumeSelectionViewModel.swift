//
//  SimilarPerfumeSelectionViewModel.swift
//  PerfumeSoul
//
//  Created by afon.com on 16.03.2026.
//  Copyright © 2026 afon.com. All rights reserved.
//

import Foundation
import Combine
import Observation

enum SimilarPerfumeSelectionField: Hashable, Identifiable {
    case first
    case second
    case third

    var id: Self { self }
}

@Observable final class SimilarPerfumeSelectionViewModel {
    var firstSearchText = ""
    var secondSearchText = ""
    var thirdSearchText = ""
    var firstSelectedPerfume: Perfume?
    var secondSelectedPerfume: Perfume?
    var thirdSelectedPerfume: Perfume?
    var searchResults: [Perfume] = []
    var isSearching = false
    var searchErrorMessage: String?
    var validationMessage: String?
    var isShowingValidationAlert = false

    var selectedPerfumes: [Perfume] {
        [
            firstSelectedPerfume,
            secondSelectedPerfume,
            thirdSelectedPerfume
        ]
        .compactMap { $0 }
    }
    
    @MainActor var hasValidOptionalSelections: Bool {
        isFieldValid(
            searchText: secondSearchText,
            selectedPerfume: secondSelectedPerfume
        )
        && isFieldValid(
            searchText: thirdSearchText,
            selectedPerfume: thirdSelectedPerfume
        )
    }
    
    @MainActor private func isFieldValid(
        searchText: String,
        selectedPerfume: Perfume?
    ) -> Bool {
        let trimmedSearchText = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmedSearchText.isEmpty || selectedPerfume != nil
    }
    
    func title(for field: SimilarPerfumeSelectionField) -> String {
        field == .first ? L10n.Discover.FindSimilar.firstPerfumeTitle : L10n.Discover.FindSimilar.additionalPerfumeTitle
    }

    func number(for field: SimilarPerfumeSelectionField) -> String {
        switch field {
        case .first: "01"
        case .second: "02"
        case .third: "03"
        }
    }

    func selectedPerfume(for field: SimilarPerfumeSelectionField) -> Perfume? {
        switch field {
        case .first: firstSelectedPerfume
        case .second: secondSelectedPerfume
        case .third: thirdSelectedPerfume
        }
    }

    func selectionTitle(for field: SimilarPerfumeSelectionField) -> String {
        selectedPerfume(for: field).map(PerfumeNameFormatter.nameWithBrand) ?? L10n.Discover.FindSimilar.perfumePlaceholder
    }
}
