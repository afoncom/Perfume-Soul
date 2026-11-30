import Foundation

struct PersonalPerfumeRecommendation {
    let perfume: Perfume
    let marketSegment: PersonalPerfumeMarketSegment
    let matchPercentage: Int
    let longevityScore: Int?
    let sillageScore: Int?
    var matchingNoteKeys: [String]?
    var id: Int { perfume.id }
    var matchingNotes: [String] { localizedMatchingNotes() }
    func localizedMatchingNotes(languageCode: String = SupportedAppLanguage.currentCode, bundle: Bundle = .main)
        -> [String]
    {
        PerfumeNoteFormatter.names(
            keys: matchingNoteKeys,
            fallbackNames: [],
            languageCode: languageCode,
            bundle: bundle
        )
    }
    init(
        perfume: Perfume,
        marketSegment: PersonalPerfumeMarketSegment,
        matchPercentage: Int,
        longevityScore: Int?,
        sillageScore: Int?,
        matchingNoteKeys: [String]? = nil
    ) {
        self.perfume = perfume
        self.marketSegment = marketSegment
        self.matchPercentage = matchPercentage
        self.longevityScore = longevityScore
        self.sillageScore = sillageScore
        self.matchingNoteKeys = matchingNoteKeys
    }
    init(response: PersonalPerfumeResponse) {
        self.init(
            perfume: Perfume(response: response.perfume),
            marketSegment: response.marketSegment,
            matchPercentage: response.matchPercentage,
            longevityScore: response.longevityScore,
            sillageScore: response.sillageScore,
            matchingNoteKeys: response.matchingNoteKeys
        )
    }
}
