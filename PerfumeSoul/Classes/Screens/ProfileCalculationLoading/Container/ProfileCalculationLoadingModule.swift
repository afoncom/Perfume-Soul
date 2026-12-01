//
//  ProfileCalculationLoadingModule.swift
//  PerfumeSoul
//

import SwiftUI
import CoreData

final class ProfileCalculationLoadingModule {
    @MainActor
    static func build(
        container: NSPersistentContainer,
        requestManager: RequestManager,
        imageLoader: PerfumeImageLoader,
        navigationController: UINavigationController?,
        onFinish: @escaping () -> Void
    ) -> UIViewController {
        let viewModel = ProfileCalculationLoadingViewModel()
        let router = ProfileCalculationLoadingRouterImpl(
            navigationController: navigationController,
            container: container,
            requestManager: requestManager,
            imageLoader: imageLoader,
            onFinish: onFinish
        )
        
        let presenter = ProfileCalculationLoadingPresenterImpl(
            viewModel: viewModel,
            router: router,
            profileService: ProfileServiceImpl(container: container),
            profileCalculationService: ProfileCalculationServiceImpl(requestManager: requestManager)
        )
        
        let view = ProfileCalculationLoadingScreen(viewModel: viewModel, presenter: presenter)
        let hostingController = UIHostingController(rootView: view)
        hostingController.hidesBottomBarWhenPushed = true

        return hostingController
    }
}
