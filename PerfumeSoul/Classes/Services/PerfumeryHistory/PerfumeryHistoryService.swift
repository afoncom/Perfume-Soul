//
//  PerfumeryHistoryService.swift
//  PerfumeSoul
//
//  Created by afon.com on 25.04.2026.
//  Copyright © 2026 afon.com. All rights reserved.
//

protocol PerfumeryHistoryService {
    func fetchPerfumeryHistory() async throws -> PerfumeryHistory
}

final class PerfumeryHistoryServiceImpl {
    let requestManager: RequestManager
    
    init(requestManager: RequestManager) {
        self.requestManager = requestManager
    }
}

extension PerfumeryHistoryServiceImpl: PerfumeryHistoryService {
    func fetchPerfumeryHistory() async throws -> PerfumeryHistory {
        let perfumeHistory: PerfumeryHistoryResponse = try await requestManager.sendRequest(request: PerfumeryHistoryRequest())
        return PerfumeryHistory(response: perfumeHistory)
    }
}
