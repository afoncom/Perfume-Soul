import Foundation

struct PersonalPerfumeResponse: Decodable {
    let perfume: PerfumeResponse
    let marketSegment: PersonalPerfumeMarketSegment
    let matchPercentage: Int
    let longevityScore: Int?
    let sillageScore: Int?
    let matchingNoteKeys: [String]?

    private enum CodingKeys: String, CodingKey {
        case marketSegment, matchPercentage, longevityScore, sillageScore, matchingNoteKeys
    }
    init(from decoder: Decoder) throws {
        perfume = try PerfumeResponse(from: decoder)
        let values = try decoder.container(keyedBy: CodingKeys.self)
        marketSegment = try values.decode(PersonalPerfumeMarketSegment.self, forKey: .marketSegment)
        matchPercentage = try values.decode(Int.self, forKey: .matchPercentage)
        longevityScore = try values.decodeIfPresent(Int.self, forKey: .longevityScore)
        sillageScore = try values.decodeIfPresent(Int.self, forKey: .sillageScore)
        matchingNoteKeys = try values.decodeIfPresent([String].self, forKey: .matchingNoteKeys)
    }
}

enum PersonalPerfumeMarketSegment: String, Decodable, CaseIterable { case luxury, daily, niche }
