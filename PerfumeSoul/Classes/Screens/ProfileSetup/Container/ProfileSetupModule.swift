//
//  ProfileSetupModule.swift
//  PerfumeSoul
//
//  Created by afon.com on 26.03.2026.
//  Copyright © 2026 afon.com. All rights reserved.
//

import SwiftUI
import CoreData

final class ProfileSetupModule {
    @MainActor
    static func build(
        container: NSPersistentContainer,
        requestManager: RequestManager,
        imageLoader: PerfumeImageLoader,
        initialProfile: Profile? = nil,
        onFinish: @escaping () -> Void
    ) -> UIViewController {
        let viewModel = if let initialProfile {
            ProfileSetupViewModel(initialProfile: initialProfile)
        } else {
            ProfileSetupViewModel()
        }
        let navigationController = UINavigationController()
        let router = ProfileSetupRouterImpl(
            navigationController: navigationController,
            container: container,
            requestManager: requestManager,
            imageLoader: imageLoader,
            onFinish: onFinish
        )
        let profileService = ProfileServiceImpl(container: container)
        let birthPlaceSearch = BirthPlaceSearchService()
        let presenter = ProfileSetupPresenterImpl(
            viewModel: viewModel,
            router: router,
            profileService: profileService,
            birthPlaceSearch: birthPlaceSearch
        )

        let view = ProfileSetupScreen(viewModel: viewModel, presenter: presenter)
        let hostingController = UIHostingController(rootView: view)

        navigationController.viewControllers = [hostingController]
        navigationController.setNavigationBarHidden(true, animated: false)

        return navigationController
    }
}
