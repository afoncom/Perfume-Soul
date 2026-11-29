//
//  WeeklyRecommendationsService.swift
//  PerfumeSoul
//
//  Created by afon.com on 07.09.2026.
//

import Foundation

protocol WeeklyRecommendationsService {
    func fetchCandidates(
        calculation: ProfileCalculation,
        excludedPerfumeIDs: [Int],
        limit: Int
    ) async throws -> [PerfumeCandidate]
}

final class WeeklyRecommendationsServiceImpl {
    private let requestManager: RequestManager

    init(requestManager: RequestManager) {
        self.requestManager = requestManager
    }
}

extension WeeklyRecommendationsServiceImpl: WeeklyRecommendationsService {
    func fetchCandidates(
        calculation: ProfileCalculation,
        excludedPerfumeIDs: [Int],
        limit: Int
    ) async throws -> [PerfumeCandidate] {
        let responses: [PerfumeCandidateResponse] = try await requestManager.sendRequest(
            request: WeeklyRecommendationsRequest(
                profile: PerfumeMatchingProfile(calculation: calculation),
                excludedPerfumeIDs: excludedPerfumeIDs,
                limit: limit
            )
        )
        let results = responses.map(PerfumeCandidate.init(response:))
        PerfumeStore().save(results.map(\.perfume))
        return results
    }
}

private struct WeeklyRecommendationsRequest: Request {
    let profile: PerfumeMatchingProfile
    let excludedPerfumeIDs: [Int]
    let limit: Int
    let path = "/recommended-perfumes/candidates"
    let httpMethod: HTTPMethod = .post

    var httpBody: Data? {
        try? JSONEncoder().encode(
            PerfumeCandidatesRequestBody(
                profile: profile,
                excludedPerfumeIDs: excludedPerfumeIDs,
                lastShownBrand: nil,
                limit: limit
            )
        )
    }
}
