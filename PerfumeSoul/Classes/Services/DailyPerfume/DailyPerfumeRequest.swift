//
//  DailyPerfumeRequest.swift
//  PerfumeSoul
//
//  Created by afon.com on 05.09.2026.
//  Copyright © 2026 afon.com. All rights reserved.
//

import Foundation

struct DailyPerfumeRequest: Request {
    let profile: PerfumeMatchingProfile
    let excludedPerfumeIDs: [Int]
    let lastShownBrand: String?
    let limit: Int
    let path: String = "/daily-perfume/candidates"
    let httpMethod: HTTPMethod = .post

    var httpBody: Data? {
        try? JSONEncoder().encode(
            PerfumeCandidatesRequestBody(
                profile: profile,
                excludedPerfumeIDs: excludedPerfumeIDs,
                lastShownBrand: lastShownBrand,
                limit: limit
            )
        )
    }
}
