import Foundation

/// Matching inputs are shared; endpoint-specific filters remain request metadata.
struct PerfumeCandidatesRequestBody: Encodable {
    let profile: PerfumeMatchingProfile
    let excludedPerfumeIDs: [Int]
    let lastShownBrand: String?
    let limit: Int

    private enum CodingKeys: String, CodingKey { case excludedPerfumeIDs, lastShownBrand, limit }

    func encode(to encoder: Encoder) throws {
        // Keep the existing flat JSON contract instead of nesting a new `profile` object.
        try profile.encode(to: encoder)
        var values = encoder.container(keyedBy: CodingKeys.self)
        try values.encode(excludedPerfumeIDs, forKey: .excludedPerfumeIDs)
        try values.encodeIfPresent(lastShownBrand, forKey: .lastShownBrand)
        try values.encode(limit, forKey: .limit)
    }
}
