//
//  SimilarPerfumesModule.swift
//  PerfumeSoul
//
//  Created by afon.com on 10.05.2026.
//  Copyright © 2026 afon.com. All rights reserved.
//

import SwiftUI
import UIKit

final class SimilarPerfumesModule {
    static func build(
        navigationController: UINavigationController?,
        selectedPerfumes: [Perfume],
        requestManager: RequestManager,
        imageLoader: PerfumeImageLoader
    ) -> UIViewController {
        let viewModel = SimilarPerfumesViewModel(selectedPerfumes: selectedPerfumes)
        let router = SimilarPerfumesRouterImpl(
            navigationController: navigationController,
            requestManager: requestManager,
            imageLoader: imageLoader
        )
        let perfumeRecommendationService = SimilarPerfumesServiceImpl(requestManager: requestManager)
        let presenter = SimilarPerfumesPresenterImpl(
            viewModel: viewModel,
            router: router,
            perfumeRecommendationService: perfumeRecommendationService
        )
        
        let view = SimilarPerfumesScreen(viewModel: viewModel, presenter: presenter, imageLoader: imageLoader)
        
        let hostingController = UIHostingController(rootView: view)
        hostingController.title = L10n.Discover.FindSimilar.resultsTitle
        hostingController.navigationItem.largeTitleDisplayMode = .never
        
        return hostingController
    }
}
