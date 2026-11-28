import Foundation

struct DailyPerfumeCandidateResponse: Decodable {
    let perfume: PerfumeResponse
    let natalScore: Double

    private enum CodingKeys: String, CodingKey { case natalScore }
    init(from decoder: Decoder) throws {
        perfume = try PerfumeResponse(from: decoder)
        let values = try decoder.container(keyedBy: CodingKeys.self)
        natalScore = try values.decode(Double.self, forKey: .natalScore)
    }
}
