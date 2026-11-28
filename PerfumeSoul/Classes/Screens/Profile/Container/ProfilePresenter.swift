//
//  ProfilePresenter.swift
//  PerfumeSoul
//
//  Created by afon.com on 15.03.2026.
//  Copyright © 2026 afon.com. All rights reserved.
//

protocol ProfilePresenter {
    @MainActor func cabinetButtonTapped()
    func personalPerfumesButtonTapped() async
    func profileDescriptionButtonTapped()
    func retryProfileCalculationButtonTapped() async
    func completeBirthDataButtonTapped() async
    func onAppear() async
    func deleteProfile() async
}

final class ProfilePresenterImpl {
    private let viewModel: ProfileViewModel
    private let router: ProfileRouter
    private let profileService: ProfileService
    private let profileCalculationService: ProfileCalculationService
    private let quizProgressService: QuizProgressService
    private let dailyQuizStateStorage: ViewStateStorage<DailyQuizState>
    private let dailyPerfumeStateStorage: ViewStateStorage<DailyPerfumeState>
    private let collectionService: PerfumeCollectionService
    private let personalRecommendationIDsStorage: PersonalRecommendationIDsStorage
    private let weeklyRecommendationsStateStorage: ViewStateStorage<WeeklyRecommendationsState>
    private let appReviewRequester: AppReviewRequester
    private let profileAvatarBuilder: ProfileAvatarBuilder
    private let notificationService: DailyNotificationService
    private let favoriteBrandsStorage: FavoriteBrandsStorage
    
    init(
        viewModel: ProfileViewModel,
        router: ProfileRouter,
        profileService: ProfileService,
        profileCalculationService: ProfileCalculationService,
        quizProgressService: QuizProgressService,
        dailyQuizStateStorage: ViewStateStorage<DailyQuizState>,
        dailyPerfumeStateStorage: ViewStateStorage<DailyPerfumeState>,
        collectionService: PerfumeCollectionService,
        personalRecommendationIDsStorage: PersonalRecommendationIDsStorage,
        weeklyRecommendationsStateStorage: ViewStateStorage<WeeklyRecommendationsState>,
        appReviewRequester: AppReviewRequester,
        profileAvatarBuilder: ProfileAvatarBuilder,
        notificationService: DailyNotificationService,
        favoriteBrandsStorage: FavoriteBrandsStorage = FavoriteBrandsStorage(userDefaults: .standard)
    ) {
        self.viewModel = viewModel
        self.router = router
        self.profileService = profileService
        self.profileCalculationService = profileCalculationService
        self.quizProgressService = quizProgressService
        self.dailyQuizStateStorage = dailyQuizStateStorage
        self.dailyPerfumeStateStorage = dailyPerfumeStateStorage
        self.collectionService = collectionService
        self.personalRecommendationIDsStorage = personalRecommendationIDsStorage
        self.weeklyRecommendationsStateStorage = weeklyRecommendationsStateStorage
        self.appReviewRequester = appReviewRequester
        self.profileAvatarBuilder = profileAvatarBuilder
        self.notificationService = notificationService
        self.favoriteBrandsStorage = favoriteBrandsStorage
    }
}

extension ProfilePresenterImpl: ProfilePresenter {
    @MainActor
    func cabinetButtonTapped() {
        router.showCabinet()
    }

    func personalPerfumesButtonTapped() async {
        let profileCalculationState = await MainActor.run {
            viewModel.profileCalculationState
        }

        switch profileCalculationState {
        case .loaded(let profileCalculation):
            await MainActor.run {
                router.showPersonalPerfumes(profileCalculation: profileCalculation)
            }
        case .loading:
            return
        case .missingBirthPlaceData, .invalidBirthData:
            await completeBirthDataButtonTapped()
        case .idle, .failed:
            await loadProfileCalculationAndOpenPersonalPerfumes()
        }
    }

    func profileDescriptionButtonTapped() {
        router.showProfileDescription()
    }

    func retryProfileCalculationButtonTapped() async {
        let profile = await MainActor.run {
            viewModel.profile
        }

        await loadProfileCalculation(profile: profile)
    }

    func completeBirthDataButtonTapped() async {
        let profile = await MainActor.run {
            viewModel.profile
        }

        guard let profile else {
            return
        }

        await MainActor.run {
            router.showProfileSetupScreen(profile: profile)
        }
    }

    func onAppear() async {
        let profile = await profileService.loadProfile()
        let quizProgress = await quizProgressService.loadProgress()

        await MainActor.run {
            setProfile(profile)
            viewModel.totalCorrectQuizAnswers = quizProgress.totalCorrectQuizAnswers
        }

        await loadProfileCalculation(profile: profile)
    }
    
    func deleteProfile() async {
        let profile = await MainActor.run {
            viewModel.profile
        }
        guard let profile else {
            return
        }
        
        await profileService.deleteProfile(profile)
        await notificationService.disableNotification(for: .dailyPerfume)
        await quizProgressService.resetProgress()
        dailyQuizStateStorage.clearState()
        dailyPerfumeStateStorage.clearState()
        collectionService.clearState()
        favoriteBrandsStorage.clear()
        personalRecommendationIDsStorage.clear()
        weeklyRecommendationsStateStorage.clearState()
        
        await MainActor.run {
            appReviewRequester.resetCompletedQuizCount()
            setProfile(nil)
            viewModel.profileCalculationState = .idle
            viewModel.totalCorrectQuizAnswers = 0
            router.showProfileSetupScreen()
        }
    }
}

extension ProfilePresenterImpl {
    private func loadProfileCalculationAndOpenPersonalPerfumes() async {
        let profile = await MainActor.run {
            viewModel.profile
        }

        await loadProfileCalculation(profile: profile)

        if let profileCalculation = await MainActor.run(body: { viewModel.profileCalculation }) {
            await MainActor.run {
                router.showPersonalPerfumes(profileCalculation: profileCalculation)
            }
        }
    }

    private func loadProfileCalculation(profile: Profile?) async {
        guard let profile else {
            await MainActor.run {
                viewModel.profileCalculationState = .idle
            }
            return
        }

        guard profile.hasCompleteBirthPlaceData else {
            await MainActor.run {
                viewModel.profileCalculationState = .missingBirthPlaceData
            }
            return
        }

        if let cachedProfileCalculation = profile.cachedProfileCalculation {
            await MainActor.run {
                viewModel.profileCalculationState = .loaded(cachedProfileCalculation)
            }
            return
        }

        await MainActor.run {
            viewModel.profileCalculationState = .loading
        }

        do {
            let profileCalculation = try await profileCalculationService.calculate(profile: profile)
            let updatedProfile = profile.withProfileCalculation(profileCalculation)
            await profileService.replaceProfile(updatedProfile)

            await MainActor.run {
                setProfile(updatedProfile)
                viewModel.profileCalculationState = .loaded(profileCalculation)
            }
        } catch is ProfileCalculationError {
            await MainActor.run {
                viewModel.profileCalculationState = .invalidBirthData
            }
        } catch {
            await MainActor.run {
                viewModel.profileCalculationState = .failed
            }
        }
    }

    private func setProfile(_ profile: Profile?) {
        viewModel.profile = profile
        viewModel.avatar = profile.map { profileAvatarBuilder.makeAvatar(name: $0.name) } ?? .placeholder
    }
}
