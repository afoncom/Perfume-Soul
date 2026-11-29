//
//  SimilarPerfumeRecommendation.swift
//  PerfumeSoul
//
//  Created by afon.com on 13.05.2026.
//  Copyright © 2026 afon.com. All rights reserved.
//

import Foundation

struct SimilarPerfumeRecommendation {
    let perfume: Perfume
    var id: Int { perfume.id }
    let matchingNotes: [String]
    let matchPercentage: Int
    let longevityScore: Int?
    let sillageScore: Int?
}

extension SimilarPerfumeRecommendation {
    init(
        response: SimilarPerfumeRecommendationResponse,
        languageCode: String = SupportedAppLanguage.currentCode,
        bundle: Bundle = .main
    ) {
        self.perfume = Perfume(response: response.perfume)
        self.matchingNotes = PerfumeNoteFormatter.names(keys: response.matchingNoteKeys, fallbackNames: response.matchingNotes, languageCode: languageCode, bundle: bundle)
        self.matchPercentage = response.matchPercentage
        self.longevityScore = response.longevityScore
        self.sillageScore = response.sillageScore
    }
}
