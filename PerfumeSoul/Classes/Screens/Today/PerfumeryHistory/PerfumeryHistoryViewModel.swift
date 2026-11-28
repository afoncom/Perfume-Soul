//
//  PerfumeryHistoryViewModel.swift
//  PerfumeSoul
//
//  Created by afon.com on 16.03.2026.
//  Copyright © 2026 afon.com. All rights reserved.
//

import Foundation
import Combine
import Observation

@Observable final class PerfumeryHistoryViewModel {
    var historyFact: PerfumeryHistory
    var isUnavailable = false
    
    init(historyFact: PerfumeryHistory) {
        self.historyFact = historyFact
    }

    var dateText: String {
        historyFact.eventDateText
    }
}
