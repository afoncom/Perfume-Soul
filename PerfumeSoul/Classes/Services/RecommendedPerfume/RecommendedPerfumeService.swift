//
//  RecommendedPerfumeService.swift
//  PerfumeSoul
//
//  Created by afon.com on 07.09.2026.
//

import Foundation

protocol RecommendedPerfumeService {
    func requestCandidates(
        calculation: ProfileCalculation,
        excludedPerfumeIDs: [Int],
        limit: Int
    ) async throws -> [DailyPerfumeCandidate]
}

final class RecommendedPerfumeServiceImpl {
    private let requestManager: RequestManager

    init(requestManager: RequestManager) {
        self.requestManager = requestManager
    }
}

extension RecommendedPerfumeServiceImpl: RecommendedPerfumeService {
    func requestCandidates(
        calculation: ProfileCalculation,
        excludedPerfumeIDs: [Int],
        limit: Int
    ) async throws -> [DailyPerfumeCandidate] {
        let responses: [DailyPerfumeCandidateResponse] = try await requestManager.sendRequest(
            request: RecommendedPerfumeRequest(
                profile: DailyPerfumeProfile(calculation: calculation),
                excludedPerfumeIDs: excludedPerfumeIDs,
                limit: limit
            )
        )
        let results = responses.map(DailyPerfumeCandidate.init(response:))
        PerfumeStore().save(results.map(\.perfume))
        return results
    }
}

private struct RecommendedPerfumeRequest: Request {
    let profile: DailyPerfumeProfile
    let excludedPerfumeIDs: [Int]
    let limit: Int
    let path = "/recommended-perfumes/candidates"
    let httpMethod: HTTPMethod = .post

    var httpBody: Data? {
        try? JSONEncoder().encode(
            Body(
                sun: profile.sun,
                moon: profile.moon,
                ascendant: profile.ascendant,
                elementBalance: profile.elementBalance,
                excludedPerfumeIDs: excludedPerfumeIDs,
                lastShownBrand: nil,
                limit: limit
            )
        )
    }

    private struct Body: Encodable {
        let sun: String
        let moon: String
        let ascendant: String
        let elementBalance: DailyPerfumeElementBalance
        let excludedPerfumeIDs: [Int]
        let lastShownBrand: String?
        let limit: Int
    }
}
