//
//  TodayModule.swift
//  PerfumeSoul
//
//  Created by afon.com on 12.03.2026.
//

import SwiftUI
import CoreData

final class TodayModule {
    static func build(
        container: NSPersistentContainer,
        requestManager: RequestManager,
        imageLoader: PerfumeImageLoader,
        onPresenterReady: ((TodayPresenter) -> Void)? = nil,
        onDailyPerfumePresenterReady: ((DailyPerfumePresenter) -> Void)? = nil
    ) -> NavigationControllerContainer {
        let viewModel = TodayViewModel()
        let navigationController = UINavigationController()
        let perfumeryHistoryService = PerfumeryHistoryServiceImpl(requestManager: requestManager)
        let dailyHoroscopeService = DailyHoroscopeServiceImpl(requestManager: requestManager)
        let router = TodayRouterImpl(
            navigationController: navigationController,
            requestManager: requestManager,
            imageLoader: imageLoader,
            dailyHoroscopeService: dailyHoroscopeService
        )
        let profileService = ProfileServiceImpl(container: container)
        let collectionService = PerfumeCollectionServiceImpl(
            storage: PerfumeCollectionStorageImpl(
                userDefaults: .standard
            )
        )
        let dailyPerfumeModule = DailyPerfumeModule.build(
            navigationController: navigationController,
            requestManager: requestManager,
            imageLoader: imageLoader,
            profileService: profileService,
            collectionService: collectionService,
            onPresenterReady: onDailyPerfumePresenterReady
        )

        let recommendedPerfumeModule = WeeklyRecommendationsModule.build(
            navigationController: navigationController,
            requestManager: requestManager,
            imageLoader: imageLoader,
            profileService: profileService,
            collectionService: collectionService
        )

        let presenter = TodayPresenterImpl(
            viewModel: viewModel,
            router: router,
            perfumeryHistoryService: perfumeryHistoryService,
            dailyHoroscopeService: dailyHoroscopeService,
            profileService: profileService
        )
        
        let view = TodayScreen(
            viewModel: viewModel,
            dailyPerfumeScreen: dailyPerfumeModule,
            recommendedPerfumeScreen: recommendedPerfumeModule,
            presenter: presenter
        )
        
        let hostingController = UIHostingController(rootView: view)
        hostingController.navigationItem.largeTitleDisplayMode = .never

        navigationController.viewControllers = [hostingController]
        navigationController.navigationBar.prefersLargeTitles = false
        onPresenterReady?(presenter)
        
        return NavigationControllerContainer(navigationController: navigationController)
    }
}
