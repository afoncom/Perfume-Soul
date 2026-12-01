import Foundation

struct SimilarPerfumeRecommendationResponse: Decodable {
    let perfume: PerfumeResponse
    let matchingNotes: [String]
    let matchPercentage: Int
    let longevityScore: Int?
    let sillageScore: Int?
    let matchingNoteKeys: [String]?

    private enum CodingKeys: String, CodingKey {
        case matchingNotes, matchPercentage, longevityScore, sillageScore, matchingNoteKeys
    }
    init(from decoder: Decoder) throws {
        perfume = try PerfumeResponse(from: decoder)
        let values = try decoder.container(keyedBy: CodingKeys.self)
        matchingNotes = try values.decode([String].self, forKey: .matchingNotes)
        matchPercentage = try values.decode(Int.self, forKey: .matchPercentage)
        longevityScore = try values.decodeIfPresent(Int.self, forKey: .longevityScore)
        sillageScore = try values.decodeIfPresent(Int.self, forKey: .sillageScore)
        matchingNoteKeys = try values.decodeIfPresent([String].self, forKey: .matchingNoteKeys)
    }
}
