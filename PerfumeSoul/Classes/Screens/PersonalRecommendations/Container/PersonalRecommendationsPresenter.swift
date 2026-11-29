//
//  PersonalRecommendationsPresenter.swift
//  PerfumeSoul
//
//  Created by afon.com on 12.04.2026.
//  Copyright © 2026 afon.com. All rights reserved.
//

import Foundation

protocol PersonalRecommendationsPresenter {
    var isPresentedInOnboarding: Bool { get }
    var shouldShowContinueButton: Bool { get }

    func onAppear() async
    func retryTapped() async
    func skipButtonTapped()
    func continueButtonTapped()
    @MainActor func perfumeTapped(_ perfume: PersonalRecommendation)
}

final class PersonalRecommendationsPresenterImpl {
    private let viewModel: PersonalRecommendationsViewModel
    private let router: PersonalRecommendationsRouter
    private let service: PersonalRecommendationsService
    private let profileCalculation: ProfileCalculation?
    private let personalRecommendationIDsStorage: PersonalRecommendationIDsStorage
    private let weeklyRecommendationsStateStorage: ViewStateStorage<WeeklyRecommendationsState>
    let isPresentedInOnboarding: Bool

    var shouldShowContinueButton: Bool {
        isPresentedInOnboarding && viewModel.canContinue
    }
    
    init(
        viewModel: PersonalRecommendationsViewModel,
        router: PersonalRecommendationsRouter,
        service: PersonalRecommendationsService,
        profileCalculation: ProfileCalculation?,
        isPresentedInOnboarding: Bool,
        personalRecommendationIDsStorage: PersonalRecommendationIDsStorage,
        weeklyRecommendationsStateStorage: ViewStateStorage<WeeklyRecommendationsState>
    ) {
        self.viewModel = viewModel
        self.router = router
        self.service = service
        self.profileCalculation = profileCalculation
        self.personalRecommendationIDsStorage = personalRecommendationIDsStorage
        self.weeklyRecommendationsStateStorage = weeklyRecommendationsStateStorage
        self.isPresentedInOnboarding = isPresentedInOnboarding
    }
}

extension PersonalRecommendationsPresenterImpl: PersonalRecommendationsPresenter {
    func onAppear() async {
        await loadPersonalPerfumes()
    }

    func retryTapped() async {
        await loadPersonalPerfumes()
    }

    func skipButtonTapped() {
        router.finishOnboarding()
    }

    func continueButtonTapped() {
        guard viewModel.canContinue else {
            return
        }

        router.finishOnboarding()
    }

    @MainActor func perfumeTapped(_ perfume: PersonalRecommendation) {
        router.showPerfumeDetailsScreen(
            perfume: perfume.perfume
        )
    }
}

extension PersonalRecommendationsPresenterImpl {
    private func loadPersonalPerfumes() async {
        guard let profileCalculation else {
            await MainActor.run {
                viewModel.state = .missingProfileCalculation
            }
            return
        }

        await MainActor.run {
            viewModel.state = .loading
        }

        do {
            let perfumes = try await service.fetchPersonalRecommendations(
                profile: PerfumeMatchingProfile(calculation: profileCalculation)
            )
            let topPerfumeIDs = perfumes.map(\.id)
            if personalRecommendationIDsStorage.loadPerfumeIDs() != topPerfumeIDs {
                personalRecommendationIDsStorage.savePerfumeIDs(topPerfumeIDs)
                weeklyRecommendationsStateStorage.clearState()
            }
            let sections = makeSections(perfumes: perfumes)

            await MainActor.run {
                viewModel.state = sections.isEmpty ? .empty : .content(sections)
            }
        } catch {
            await MainActor.run {
                viewModel.state = .requestFailed
            }
        }
    }

    private func makeSections(perfumes: [PersonalRecommendation]) -> [PersonalRecommendationsSection] {
        PerfumeMarketSegment.allCases.compactMap { segment in
            let segmentPerfumes = perfumes.filter { $0.marketSegment == segment }
            guard !segmentPerfumes.isEmpty else {
                return nil
            }

            return PersonalRecommendationsSection(
                title: title(for: segment),
                perfumes: segmentPerfumes,
                description: description(for: segment)
            )
        }
    }

    private func title(for segment: PerfumeMarketSegment) -> String {
        switch segment {
        case .luxury:
            L10n.PersonalPerfume.Section.Luxury.title
        case .daily:
            L10n.PersonalPerfume.Section.Daily.title
        case .niche:
            L10n.PersonalPerfume.Section.Niche.title
        }
    }

    private func description(for segment: PerfumeMarketSegment) -> String {
        switch segment {
        case .luxury:
            L10n.PersonalPerfume.Section.Luxury.description
        case .daily:
            L10n.PersonalPerfume.Section.Daily.description
        case .niche:
            L10n.PersonalPerfume.Section.Niche.description
        }
    }
}
