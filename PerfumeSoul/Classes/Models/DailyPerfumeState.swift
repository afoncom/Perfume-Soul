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
    var currentPerfume: Perfume? {
        didSet { currentPerfumeID = currentPerfume?.id }
    }
    private(set) var currentPerfumeID: Int?
    var currentReaction: DailyPerfumeReaction?
    var shownPerfumeIDs: [Int]
    var savedPerfumes: [Perfume] {
        didSet {
            savedPerfumeIDs = PerfumeStateCoding.updatingIDs(savedPerfumeIDs, from: oldValue, to: savedPerfumes)
        }
    }
    private(set) var savedPerfumeIDs: [Int]
    var dislikedPerfumeIDs: [Int]
    var lastShownBrand: String?

    init(
        profileCalculationCacheKey: String?,
        dayKey: String,
        currentPerfume: Perfume?,
        currentReaction: DailyPerfumeReaction?,
        shownPerfumeIDs: [Int],
        savedPerfumes: [Perfume],
        dislikedPerfumeIDs: [Int],
        lastShownBrand: String?
    ) {
        self.profileCalculationCacheKey = profileCalculationCacheKey
        self.dayKey = dayKey
        self.currentPerfume = currentPerfume
        self.currentPerfumeID = currentPerfume?.id
        self.currentReaction = currentReaction
        self.shownPerfumeIDs = shownPerfumeIDs
        self.savedPerfumes = savedPerfumes
        self.savedPerfumeIDs = savedPerfumes.map(\.id)
        self.dislikedPerfumeIDs = dislikedPerfumeIDs
        self.lastShownBrand = lastShownBrand
    }
}

extension DailyPerfumeState: PerfumeCardState {
    static let legacyCardKeys = ["currentPerfume", "savedPerfumes"]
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
        currentPerfumeID = currentID ?? legacyCurrent?.id
        savedPerfumeIDs = savedIDs ?? legacySaved.map(\.id)
        profileCalculationCacheKey = try values.decodeIfPresent(String.self, forKey: .profileCalculationCacheKey)
        dayKey = try values.decode(String.self, forKey: .dayKey)
        currentReaction = try values.decodeIfPresent(DailyPerfumeReaction.self, forKey: .currentReaction)
        shownPerfumeIDs = try values.decode([Int].self, forKey: .shownPerfumeIDs)
        dislikedPerfumeIDs = try values.decode([Int].self, forKey: .dislikedPerfumeIDs)
        lastShownBrand = try values.decodeIfPresent(String.self, forKey: .lastShownBrand)
    }

    func encode(to encoder: Encoder) throws {
        var values = encoder.container(keyedBy: CodingKeys.self)
        try values.encodeIfPresent(currentPerfumeID, forKey: .currentPerfumeID)
        try values.encode(savedPerfumeIDs, forKey: .savedPerfumeIDs)
        if let store = encoder.userInfo[.perfumeStore] as? PerfumeStore {
            store.save((currentPerfume.map { [$0] } ?? []) + savedPerfumes)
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
