//
//  CatalogModule.swift
//  PerfumeSoul
//
//  Created by afon.com on 21.05.2026.
//  Copyright © 2026 afon.com. All rights reserved.
//

import SwiftUI

final class CatalogModule {
    @MainActor static func build(requestManager: RequestManager, imageLoader: PerfumeImageLoader) -> NavigationControllerContainer {
        let viewModel = CatalogViewModel()
        let perfumeSearchService = PerfumeSearchServiceImpl(requestManager: requestManager)
        let navigationController = UINavigationController()
        let router = CatalogRouterImpl(
            navigationController: navigationController,
            requestManager: requestManager,
            imageLoader: imageLoader
        )
        let presenter = CatalogPresenterImpl(
            viewModel: viewModel,
            router: router,
            catalogService: CatalogServiceImpl(requestManager: requestManager),
            perfumeSearchService: perfumeSearchService,
            collectionService: PerfumeCollectionServiceImpl(
                storage: PerfumeCollectionStorageImpl(userDefaults: .standard)
            ),
            favoriteBrandsStorage: FavoriteBrandsStorage(userDefaults: .standard)
        )

        let view = CatalogScreen(viewModel: viewModel, presenter: presenter, imageLoader: imageLoader)
        let hostingController = UIHostingController(rootView: view)
        hostingController.title = String(localized: "catalog.title")
        navigationController.setViewControllers([hostingController], animated: false)
        navigationController.navigationBar.prefersLargeTitles = true

        return NavigationControllerContainer(navigationController: navigationController)
    }
}
