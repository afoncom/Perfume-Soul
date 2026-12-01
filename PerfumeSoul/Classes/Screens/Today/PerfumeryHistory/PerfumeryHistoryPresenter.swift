//
//  PerfumeryHistoryPresenter.swift
//  PerfumeSoul
//
//  Created by afon.com on 16.03.2026.
//  Copyright © 2026 afon.com. All rights reserved.
//

protocol PerfumeryHistoryPresenter {
    func refresh() async
}

final class PerfumeryHistoryPresenterImpl {
    private let viewModel: PerfumeryHistoryViewModel
    private let router: PerfumeryHistoryRouter
    private let perfumeryHistoryService: PerfumeryHistoryService
    @MainActor private var latestLoadID = 0
    
    init(
        viewModel: PerfumeryHistoryViewModel,
        router: PerfumeryHistoryRouter,
        perfumeryHistoryService: PerfumeryHistoryService
    ) {
        self.viewModel = viewModel
        self.router = router
        self.perfumeryHistoryService = perfumeryHistoryService
    }
}

extension PerfumeryHistoryPresenterImpl: PerfumeryHistoryPresenter {
    @MainActor
    func refresh() async {
        latestLoadID += 1
        let loadID = latestLoadID
        do {
            let historyFact = try await perfumeryHistoryService.fetchPerfumeryHistory()
            guard loadID == latestLoadID else {
                return
            }
            viewModel.historyFact = historyFact
            viewModel.isUnavailable = false
        } catch {
            if loadID == latestLoadID {
                viewModel.isUnavailable = true
            }
        }
    }
}
