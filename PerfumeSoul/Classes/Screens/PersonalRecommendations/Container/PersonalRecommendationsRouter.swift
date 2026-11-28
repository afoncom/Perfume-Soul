//
//  PersonalRecommendationsRouter.swift
//  PerfumeSoul
//
//  Created by afon.com on 12.04.2026.
//  Copyright © 2026 afon.com. All rights reserved.
//

import UIKit

protocol PersonalRecommendationsRouter {
    func finishOnboarding()
    @MainActor func showPerfumeDetailsScreen(perfume: Perfume)
}

final class PersonalRecommendationsRouterImpl {
    private let onFinish: (() -> Void)?
    private weak var navigationController: UINavigationController?
    private let imageLoader: PerfumeImageLoader
    private let requestManager: RequestManager

    init(
        navigationController: UINavigationController?,
        requestManager: RequestManager,
        imageLoader: PerfumeImageLoader,
        onFinish: (() -> Void)? = nil
    ) {
        self.navigationController = navigationController
        self.requestManager = requestManager
        self.imageLoader = imageLoader
        self.onFinish = onFinish
    }
}

extension PersonalRecommendationsRouterImpl: PersonalRecommendationsRouter {
    func finishOnboarding() {
        onFinish?()
    }

    @MainActor func showPerfumeDetailsScreen(perfume: Perfume) {
        navigationController?.pushViewController(
            PerfumeDetailsModule.build(
                perfume: perfume,
                requestManager: requestManager,
                imageLoader: imageLoader
            ),
            animated: true
        )
    }
}
