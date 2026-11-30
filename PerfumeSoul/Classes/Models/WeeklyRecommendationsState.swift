//
//  WeeklyRecommendationsState.swift
//  PerfumeSoul
//
//  Created by afon.com on 11.10.2026.
//  Copyright © 2026 afon.com. All rights reserved.
//

import Foundation

struct WeeklyRecommendationsState: StorableViewState, Equatable {
    var perfumes: [Perfume] {
        didSet { perfumeIDs = PerfumeStateCoding.updatingIDs(perfumeIDs, from: oldValue, to: perfumes) }
    }
    var reservePerfumes: [Perfume] {
        didSet {
            reservePerfumeIDs = PerfumeStateCoding.updatingIDs(reservePerfumeIDs, from: oldValue, to: reservePerfumes)
        }
    }
    private(set) var perfumeIDs: [Int]
    private(set) var reservePerfumeIDs: [Int]
    var topPerfumeIDs: [Int]
    var profileCalculationCacheKey: String?
    var weekKey: String
    var resolvedExcludedPerfumeIDs: [Int]?

    init(
        perfumes: [Perfume],
        reservePerfumes: [Perfume],
        topPerfumeIDs: [Int],
        profileCalculationCacheKey: String? = nil,
        weekKey: String,
        resolvedExcludedPerfumeIDs: [Int]? = nil,
        perfumeIDs: [Int]? = nil,
        reservePerfumeIDs: [Int]? = nil
    ) {
        self.perfumes = perfumes
        self.reservePerfumes = reservePerfumes
        self.perfumeIDs = perfumeIDs ?? perfumes.map(\.id)
        self.reservePerfumeIDs = reservePerfumeIDs ?? reservePerfumes.map(\.id)
        self.topPerfumeIDs = topPerfumeIDs
        self.profileCalculationCacheKey = profileCalculationCacheKey
        self.weekKey = weekKey
        self.resolvedExcludedPerfumeIDs = resolvedExcludedPerfumeIDs
    }
}

extension WeeklyRecommendationsState: PerfumeCardState {
    static let legacyCardKeys = ["perfumes", "reservePerfumes"]
    private enum CodingKeys: String, CodingKey {
        case perfumes, perfumeIDs, reservePerfumes, reservePerfumeIDs, topPerfumeIDs
        case profileCalculationCacheKey, weekKey, resolvedExcludedPerfumeIDs
    }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        let store = decoder.userInfo[.perfumeStore] as? PerfumeStore
        let legacyPerfumes = try values.decodeIfPresent([Perfume].self, forKey: .perfumes) ?? []
        let legacyReserve = try values.decodeIfPresent([Perfume].self, forKey: .reservePerfumes) ?? []
        perfumeIDs = try values.decodeIfPresent([Int].self, forKey: .perfumeIDs) ?? legacyPerfumes.map(\.id)
        reservePerfumeIDs = try values.decodeIfPresent([Int].self, forKey: .reservePerfumeIDs) ?? legacyReserve.map(\.id)
        perfumes = PerfumeStateCoding.resolve(
            legacy: legacyPerfumes,
            ids: perfumeIDs,
            store: store
        )
        reservePerfumes = PerfumeStateCoding.resolve(
            legacy: legacyReserve,
            ids: reservePerfumeIDs,
            store: store
        )
        topPerfumeIDs = try values.decode([Int].self, forKey: .topPerfumeIDs)
        profileCalculationCacheKey = try values.decodeIfPresent(String.self, forKey: .profileCalculationCacheKey)
        weekKey = try values.decode(String.self, forKey: .weekKey)
        resolvedExcludedPerfumeIDs = try values.decodeIfPresent([Int].self, forKey: .resolvedExcludedPerfumeIDs)
    }

    func encode(to encoder: Encoder) throws {
        var values = encoder.container(keyedBy: CodingKeys.self)
        try values.encode(perfumeIDs, forKey: .perfumeIDs)
        try values.encode(reservePerfumeIDs, forKey: .reservePerfumeIDs)
        if let store = encoder.userInfo[.perfumeStore] as? PerfumeStore {
            store.save(perfumes + reservePerfumes)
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
