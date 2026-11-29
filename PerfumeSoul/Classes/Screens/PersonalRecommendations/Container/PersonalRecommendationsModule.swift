//
//  PersonalRecommendationsModule.swift
//  PerfumeSoul
//
//  Created by afon.com on 12.04.2026.
//  Copyright © 2026 afon.com. All rights reserved.
//

import SwiftUI

final class PersonalRecommendationsModule {
    static func build(
        profileCalculation: ProfileCalculation?,
        requestManager: RequestManager,
        imageLoader: PerfumeImageLoader,
        navigationController: UINavigationController?,
        onFinish: (() -> Void)? = nil
    ) -> UIViewController {
        let viewModel = PersonalRecommendationsViewModel()
        let router = PersonalRecommendationsRouterImpl(
            navigationController: navigationController,
            requestManager: requestManager,
            imageLoader: imageLoader,
            onFinish: onFinish
        )
        let service = PersonalRecommendationsServiceImpl(requestManager: requestManager)
        let presenter = PersonalRecommendationsPresenterImpl(
            viewModel: viewModel,
            router: router,
            service: service,
            profileCalculation: profileCalculation,
            isPresentedInOnboarding: onFinish != nil,
            personalRecommendationIDsStorage: PersonalRecommendationIDsStorageImpl(userDefaults: .standard),
            weeklyRecommendationsStateStorage: ViewStateStorage<WeeklyRecommendationsState>(
                userDefaults: .standard,
                storableKey: "recommendedPerfume.state"
            )
        )
        
        let view = PersonalRecommendationsScreen(viewModel: viewModel, presenter: presenter, imageLoader: imageLoader)
        let hostingController = UIHostingController(rootView: view)
        hostingController.navigationItem.largeTitleDisplayMode = .never
        hostingController.hidesBottomBarWhenPushed = true

        return hostingController
    }
}
