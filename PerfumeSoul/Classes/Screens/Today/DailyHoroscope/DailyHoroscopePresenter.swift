//
//  DailyHoroscopePresenter.swift
//  PerfumeSoul
//
//  Created by afon.com on 16.03.2026.
//  Copyright © 2026 afon.com. All rights reserved.
//

protocol DailyHoroscopePresenter {
    func refresh() async
}

final class DailyHoroscopePresenterImpl {
    private let viewModel: DailyHoroscopeViewModel
    private let router: DailyHoroscopeRouter
    private let dailyHoroscopeService: DailyHoroscopeService
    @MainActor private var latestLoadID = 0
    
    init(
        viewModel: DailyHoroscopeViewModel,
        router: DailyHoroscopeRouter,
        dailyHoroscopeService: DailyHoroscopeService
    ) {
        self.viewModel = viewModel
        self.router = router
        self.dailyHoroscopeService = dailyHoroscopeService
    }
}

extension DailyHoroscopePresenterImpl: DailyHoroscopePresenter {
    @MainActor
    func refresh() async {
        latestLoadID += 1
        let loadID = latestLoadID
        do {
            let horoscopes = try await dailyHoroscopeService.fetchDailyHoroscopes()
            guard loadID == latestLoadID else {
                return
            }
            guard let personal = horoscopes.first(where: { $0.sign == viewModel.personalDailyHoroscope.sign }) else {
                viewModel.isUnavailable = true
                return
            }
            viewModel.dailyHoroscopes = horoscopes
            viewModel.personalDailyHoroscope = personal
            viewModel.isUnavailable = false
        } catch {
            if loadID == latestLoadID {
                viewModel.isUnavailable = true
            }
        }
    }
}
