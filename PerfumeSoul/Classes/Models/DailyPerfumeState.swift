//
//  DailyPerfumeState.swift
//  PerfumeSoul
//
//  Created by afon.com on 05.09.2026.
//  Copyright © 2026 afon.com. All rights reserved.
//

import Foundation

enum DailyPerfumeReaction: String, Codable, Equatable {
    case pending
    case saved
    case dismissed
}

struct DailyPerfumeState: StorableViewState, Equatable {
    var profileCalculationCacheKey: String?
    var dayKey: String
    var currentPerfume: Perfume?
    var currentReaction: DailyPerfumeReaction?
    var shownPerfumeIDs: [Int]
    var savedPerfumes: [Perfume]
    var dislikedPerfumeIDs: [Int]
    var lastShownBrand: String?
}

extension DailyPerfumeState: PerfumeCardState {
    private enum CodingKeys: String, CodingKey {
        case profileCalculationCacheKey, dayKey, currentPerfume, currentPerfumeID, currentReaction
        case shownPerfumeIDs, savedPerfumes, savedPerfumeIDs, dislikedPerfumeIDs, lastShownBrand
    }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        let store = decoder.userInfo[.perfumeStore] as? PerfumeStore
        let legacyCurrent = try values.decodeIfPresent(Perfume.self, forKey: .currentPerfume)
        let currentID = try values.decodeIfPresent(Int.self, forKey: .currentPerfumeID)
        currentPerfume =
            PerfumeStateCoding.resolve(
                legacy: legacyCurrent.map { [$0] } ?? [],
                ids: currentID.map { [$0] },
                store: store
            ).first
        let legacySaved = try values.decodeIfPresent([Perfume].self, forKey: .savedPerfumes) ?? []
        let savedIDs = try values.decodeIfPresent([Int].self, forKey: .savedPerfumeIDs)
        savedPerfumes = PerfumeStateCoding.resolve(legacy: legacySaved, ids: savedIDs, store: store)
        profileCalculationCacheKey = try values.decodeIfPresent(String.self, forKey: .profileCalculationCacheKey)
        dayKey = try values.decode(String.self, forKey: .dayKey)
        currentReaction = try values.decodeIfPresent(DailyPerfumeReaction.self, forKey: .currentReaction)
        shownPerfumeIDs = try values.decode([Int].self, forKey: .shownPerfumeIDs)
        dislikedPerfumeIDs = try values.decode([Int].self, forKey: .dislikedPerfumeIDs)
        lastShownBrand = try values.decodeIfPresent(String.self, forKey: .lastShownBrand)
    }

    func encode(to encoder: Encoder) throws {
        var values = encoder.container(keyedBy: CodingKeys.self)
        if let store = encoder.userInfo[.perfumeStore] as? PerfumeStore {
            store.save((currentPerfume.map { [$0] } ?? []) + savedPerfumes)
            try values.encodeIfPresent(currentPerfume?.id, forKey: .currentPerfumeID)
            try values.encode(savedPerfumes.map(\.id), forKey: .savedPerfumeIDs)
        } else {
            try values.encodeIfPresent(currentPerfume, forKey: .currentPerfume)
            try values.encode(savedPerfumes, forKey: .savedPerfumes)
        }
        try values.encodeIfPresent(profileCalculationCacheKey, forKey: .profileCalculationCacheKey)
        try values.encode(dayKey, forKey: .dayKey)
        try values.encodeIfPresent(currentReaction, forKey: .currentReaction)
        try values.encode(shownPerfumeIDs, forKey: .shownPerfumeIDs)
        try values.encode(dislikedPerfumeIDs, forKey: .dislikedPerfumeIDs)
        try values.encodeIfPresent(lastShownBrand, forKey: .lastShownBrand)
    }
}
