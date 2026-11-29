//
//  WeeklyRecommendationsModule.swift
//  PerfumeSoul
//
//  Created by afon.com on 07.09.2026.
//

import UIKit

final class WeeklyRecommendationsModule {
    static func build(
        navigationController: UINavigationController?,
        requestManager: RequestManager,
        imageLoader: PerfumeImageLoader,
        profileService: ProfileService,
        collectionService: PerfumeCollectionService
    ) -> WeeklyRecommendationsScreen {
        let viewModel = WeeklyRecommendationsViewModel()
        let presenter = WeeklyRecommendationsPresenterImpl(
            viewModel: viewModel,
            service: WeeklyRecommendationsServiceImpl(requestManager: requestManager),
            profileService: profileService,
            collectionService: collectionService,
            personalRecommendationIDsStorage: PersonalRecommendationIDsStorageImpl(userDefaults: .standard),
            stateStorage: ViewStateStorage<WeeklyRecommendationsState>(
                userDefaults: .standard,
                storableKey: "recommendedPerfume.state"
            ),
            router: WeeklyRecommendationsRouterImpl(
                navigationController: navigationController,
                requestManager: requestManager,
                imageLoader: imageLoader
            )
        )
        return WeeklyRecommendationsScreen(viewModel: viewModel, presenter: presenter, imageLoader: imageLoader)
    }
}
