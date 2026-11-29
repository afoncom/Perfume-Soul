//
//  PersonalRecommendationsService.swift
//  PerfumeSoul
//
//  Created by afon.com on 17.04.2026.
//  Copyright © 2026 afon.com. All rights reserved.
//

protocol PersonalRecommendationsService {
    func fetchPersonalRecommendations(profile: PerfumeMatchingProfile) async throws -> [PersonalRecommendation]
}

final class PersonalRecommendationsServiceImpl {
    private let requestManager: RequestManager

    init(requestManager: RequestManager) {
        self.requestManager = requestManager
    }
}

extension PersonalRecommendationsServiceImpl: PersonalRecommendationsService {
    func fetchPersonalRecommendations(profile: PerfumeMatchingProfile) async throws -> [PersonalRecommendation] {
        let responses: [PersonalRecommendationsResponse] = try await requestManager.sendRequest(
            request: PersonalRecommendationsRequest(profile: profile)
        )
        let results = responses.map(PersonalRecommendation.init(response:))
        PerfumeStore().save(results.map(\.perfume))
        return results
    }
}
