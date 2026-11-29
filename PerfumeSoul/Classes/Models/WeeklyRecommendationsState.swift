//
//  WeeklyRecommendationsState.swift
//  PerfumeSoul
//
//  Created by afon.com on 11.10.2026.
//  Copyright © 2026 afon.com. All rights reserved.
//

import Foundation

struct WeeklyRecommendationsState: StorableViewState, Equatable {
    var perfumes: [Perfume]
    var reservePerfumes: [Perfume]
    var topPerfumeIDs: [Int]
    var profileCalculationCacheKey: String?
    var weekKey: String
    var resolvedExcludedPerfumeIDs: [Int]?
}

extension WeeklyRecommendationsState: PerfumeCardState {
    private enum CodingKeys: String, CodingKey {
        case perfumes, perfumeIDs, reservePerfumes, reservePerfumeIDs, topPerfumeIDs
        case profileCalculationCacheKey, weekKey, resolvedExcludedPerfumeIDs
    }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        let store = decoder.userInfo[.perfumeStore] as? PerfumeStore
        perfumes = PerfumeStateCoding.resolve(
            legacy: try values.decodeIfPresent([Perfume].self, forKey: .perfumes) ?? [],
            ids: try values.decodeIfPresent([Int].self, forKey: .perfumeIDs),
            store: store
        )
        reservePerfumes = PerfumeStateCoding.resolve(
            legacy: try values.decodeIfPresent([Perfume].self, forKey: .reservePerfumes) ?? [],
            ids: try values.decodeIfPresent([Int].self, forKey: .reservePerfumeIDs),
            store: store
        )
        topPerfumeIDs = try values.decode([Int].self, forKey: .topPerfumeIDs)
        profileCalculationCacheKey = try values.decodeIfPresent(String.self, forKey: .profileCalculationCacheKey)
        weekKey = try values.decode(String.self, forKey: .weekKey)
        resolvedExcludedPerfumeIDs = try values.decodeIfPresent([Int].self, forKey: .resolvedExcludedPerfumeIDs)
    }

    func encode(to encoder: Encoder) throws {
        var values = encoder.container(keyedBy: CodingKeys.self)
        if let store = encoder.userInfo[.perfumeStore] as? PerfumeStore {
            store.save(perfumes + reservePerfumes)
            try values.encode(perfumes.map(\.id), forKey: .perfumeIDs)
            try values.encode(reservePerfumes.map(\.id), forKey: .reservePerfumeIDs)
        } else {
            try values.encode(perfumes, forKey: .perfumes)
            try values.encode(reservePerfumes, forKey: .reservePerfumes)
        }
        try values.encode(topPerfumeIDs, forKey: .topPerfumeIDs)
        try values.encodeIfPresent(profileCalculationCacheKey, forKey: .profileCalculationCacheKey)
        try values.encode(weekKey, forKey: .weekKey)
        try values.encodeIfPresent(resolvedExcludedPerfumeIDs, forKey: .resolvedExcludedPerfumeIDs)
    }
}
