//
//  WeeklyRecommendationsViewModel.swift
//  PerfumeSoul
//
//  Created by afon.com on 07.09.2026.
//

import Foundation
import Observation

enum WeeklyRecommendationsViewState: Equatable {
    case loading
    case content([Perfume])
    case empty
    case missingProfile
    case failed
}


@Observable final class WeeklyRecommendationsViewModel {
    var state: WeeklyRecommendationsViewState = .loading
    var isLoading = false
    var shouldRefreshAfterLoading = false
    
    var todayDate: Date {
        Date()
    }
}
