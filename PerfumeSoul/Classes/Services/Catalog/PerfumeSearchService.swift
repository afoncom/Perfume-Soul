//
//  PerfumeSearchService.swift
//  PerfumeSoul
//
//  Created by afon.com on 21.05.2026.
//  Copyright © 2026 afon.com. All rights reserved.
//

protocol PerfumeSearchService {
    func searchPerfumes(
        searchText: String,
        offset: Int,
        limit: Int
    ) async throws -> PerfumePage

    func recordUnfoundSearch(
        query: String,
        context: PerfumeSearchContext
    ) async
}

enum PerfumeSearchContext: String {
    case library
    case similarFinder = "similar_finder"
    case compare
}

final class PerfumeSearchServiceImpl {
    private let requestManager: RequestManager

    init(requestManager: RequestManager) {
        self.requestManager = requestManager
    }
}

extension PerfumeSearchServiceImpl: PerfumeSearchService {
    func searchPerfumes(
        searchText: String,
        offset: Int,
        limit: Int
    ) async throws -> PerfumePage {
        let response: PerfumePageResponse = try await requestManager.sendRequest(
            request: PerfumeSearchRequest(
                searchText: searchText,
                offset: offset,
                limit: limit
            )
        )

        return PerfumePage(
            items: PerfumeStore().mapAndStore(response.items),
            hasMore: response.hasMore
        )
    }

    func recordUnfoundSearch(
        query: String,
        context: PerfumeSearchContext
    ) async {
        let trimmedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard (3...120).contains(trimmedQuery.count) else {
            return
        }

        let _: UnfoundSearchLogResponse? = try? await requestManager.sendRequest(
            request: UnfoundSearchLogRequest(query: trimmedQuery, context: context)
        )
    }
}
