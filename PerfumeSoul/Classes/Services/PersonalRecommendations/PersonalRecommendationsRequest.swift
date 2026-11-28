//
//  PersonalRecommendationsRequest.swift
//  PerfumeSoul
//
//  Created by afon.com on 18.07.2026.
//  Copyright © 2026 afon.com. All rights reserved.
//

import Foundation

struct PersonalRecommendationsRequest: Request {
    let profile: PerfumeMatchingProfile
    let path: String = "/personal-perfumes"
    let httpMethod: HTTPMethod = .post

    var httpBody: Data? {
        try? JSONEncoder().encode(profile)
    }
}
