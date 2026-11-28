//
//  TodayPresenter.swift
//  PerfumeSoul
//
//  Created by afon.com on 12.03.2026.
//

import Foundation

protocol TodayPresenter {
    func onAppear() async
    @MainActor
    func notificationOpened(_ kind: DailyNotificationKind)
    func dailyHoroscopeTapped()
    func perfumeryHistoryTapped()
}

final class TodayPresenterImpl {
    private let viewModel: TodayViewModel
    private let router: TodayRouter
    private let perfumeryHistoryService: PerfumeryHistoryService
    private let dailyHoroscopeService: DailyHoroscopeService
    private let profileService: ProfileService
    @MainActor private var latestLoadID = 0
    
    init(
        viewModel: TodayViewModel,
        router: TodayRouter,
        perfumeryHistoryService: PerfumeryHistoryService,
        dailyHoroscopeService: DailyHoroscopeService,
        profileService: ProfileService
    ) {
        self.viewModel = viewModel
        self.router = router
        self.perfumeryHistoryService = perfumeryHistoryService
        self.dailyHoroscopeService = dailyHoroscopeService
        self.profileService = profileService
    }
}

extension TodayPresenterImpl: TodayPresenter {
    @MainActor
    func notificationOpened(_ kind: DailyNotificationKind) {
        viewModel.notificationTarget = kind
        viewModel.refreshID += 1
    }

    @MainActor
    func onAppear() async {
        latestLoadID += 1
        let loadID = latestLoadID
        viewModel.viewState = .loading
        viewModel.isLoadingHoroscope = true
        async let historyFactTask = perfumeryHistoryService.fetchPerfumeryHistory()
        async let dailyHoroscopesTask = dailyHoroscopeService.fetchDailyHoroscopes()
        async let profileTask = profileService.loadProfile()

        let profile = await profileTask
        let dailyHoroscopes = (try? await dailyHoroscopesTask) ?? []
        guard loadID == latestLoadID else {
            return
        }
        let userSign = profile?.preferredZodiacSign
        viewModel.dailyHoroscopes = dailyHoroscopes
        viewModel.hasPreferredZodiacSign = userSign != nil
        viewModel.personalHoroscope = dailyHoroscopes.first { horoscope in
            horoscope.sign == userSign
        }
        viewModel.isLoadingHoroscope = false

        do {
            let historyFact = try await historyFactTask
            guard loadID == latestLoadID else {
                return
            }
            viewModel.historyFact = historyFact
            viewModel.viewState = .loaded(historyFact: historyFact)
        } catch {
            guard loadID == latestLoadID else {
                return
            }
            viewModel.historyFact = nil
            viewModel.viewState = .unavailable
        }
    }

    func dailyHoroscopeTapped() {
        guard let personalHoroscope = viewModel.personalHoroscope else {
            return
        }

        router.showDailyHoroscopeScreen(
            personalDailyHoroscope: personalHoroscope,
            dailyHoroscopes: viewModel.dailyHoroscopes
        )
    }
    
    func perfumeryHistoryTapped() {
        guard case let .loaded(historyFact) = viewModel.viewState else {
            return
        }

        router.showPerfumeryHistoryScreen(historyFact: historyFact)
    }
}
