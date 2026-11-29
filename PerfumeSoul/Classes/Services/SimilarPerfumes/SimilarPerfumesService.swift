//
//  SimilarPerfumesService.swift
//  PerfumeSoul
//
//  Created by afon.com on 13.05.2026.
//  Copyright © 2026 afon.com. All rights reserved.
//

protocol SimilarPerfumesService {
    func fetchSimilarPerfumes(perfumeIDs: [Int]) async throws -> [SimilarPerfumeRecommendation]
}

final class SimilarPerfumesServiceImpl {
    private let requestManager: RequestManager
    
    init(requestManager: RequestManager) {
        self.requestManager = requestManager
    }
}

extension SimilarPerfumesServiceImpl: SimilarPerfumesService {
    func fetchSimilarPerfumes(perfumeIDs: [Int]) async throws -> [SimilarPerfumeRecommendation] {
        let perfumeRecommendations: [SimilarPerfumeRecommendationResponse] = try await requestManager.sendRequest(
            request: SimilarPerfumesRequest(perfumeIDs: perfumeIDs)
        )
        let results = perfumeRecommendations.map { SimilarPerfumeRecommendation(response: $0) }
        PerfumeStore().save(results.map(\.perfume))
        return results
    }
}
