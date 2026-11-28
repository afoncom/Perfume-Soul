//
//  ProfileRouter.swift
//  PerfumeSoul
//
//  Created by afon.com on 15.03.2026.
//  Copyright © 2026 afon.com. All rights reserved.
//

import UIKit
import CoreData

protocol ProfileRouter {
    @MainActor func showCabinet()
    func showPersonalPerfumes(profileCalculation: ProfileCalculation?)
    func showProfileDescription()
    func showProfileSetupScreen(profile: Profile)
    func showProfileSetupScreen()
}

final class ProfileRouterImpl {
    private weak var navigationController: UINavigationController?
    private let container: NSPersistentContainer
    private let imageLoader: PerfumeImageLoader
    private let requestManager: RequestManager
    private let onProfileSetupRequested: (Profile?) -> Void
    
    init(
        navigationController: UINavigationController?,
        container: NSPersistentContainer,
        requestManager: RequestManager,
        imageLoader: PerfumeImageLoader,
        onProfileSetupRequested: @escaping (Profile?) -> Void
    ) {
        self.navigationController = navigationController
        self.container = container
        self.requestManager = requestManager
        self.imageLoader = imageLoader
        self.onProfileSetupRequested = onProfileSetupRequested
    }
}

extension ProfileRouterImpl: ProfileRouter {
    @MainActor func showCabinet() {
        navigationController?.pushViewController(
            CabinetModule.build(
                navigationController: navigationController,
                requestManager: requestManager,
                imageLoader: imageLoader
            ),
            animated: true
        )
    }

    func showPersonalPerfumes(profileCalculation: ProfileCalculation?) {
        let screen = PersonalRecommendationsModule.build(
            profileCalculation: profileCalculation,
            requestManager: requestManager,
            imageLoader: imageLoader,
            navigationController: navigationController
        )
        navigationController?.pushViewController(screen, animated: true)
    }

    func showProfileDescription() {
        let screen = ProfileDescriptionModule.build(
            container: container,
            requestManager: requestManager,
            imageLoader: imageLoader
        )
        navigationController?.pushViewController(screen, animated: true)
    }

    func showProfileSetupScreen(profile: Profile) {
        onProfileSetupRequested(profile)
    }
    
    func showProfileSetupScreen() {
        onProfileSetupRequested(nil)
    }
}
