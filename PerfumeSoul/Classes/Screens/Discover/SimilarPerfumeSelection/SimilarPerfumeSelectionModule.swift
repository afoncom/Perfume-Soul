//
//  SimilarPerfumeSelectionModule.swift
//  PerfumeSoul
//
//  Created by afon.com on 16.03.2026.
//  Copyright © 2026 afon.com. All rights reserved.
//

import SwiftUI
import UIKit

final class SimilarPerfumeSelectionModule {
    static func build(
        navigationController: UINavigationController?,
        requestManager: RequestManager,
        imageLoader: PerfumeImageLoader
    ) -> UIViewController {
        let viewModel = SimilarPerfumeSelectionViewModel()
        let router = SimilarPerfumeSelectionRouterImpl(
            navigationController: navigationController,
            requestManager: requestManager,
            imageLoader: imageLoader
        )
        let perfumeSearchService = PerfumeSearchServiceImpl(requestManager: requestManager)
        let presenter = SimilarPerfumeSelectionPresenterImpl(
            viewModel: viewModel,
            router: router,
            perfumeSearchService: perfumeSearchService
        )
        
        let view = SimilarPerfumeSelectionScreen(viewModel: viewModel, presenter: presenter, imageLoader: imageLoader)
        
        let hostingController = UIHostingController(rootView: view)
        hostingController.title = L10n.Discover.FindSimilar.title
        hostingController.navigationItem.largeTitleDisplayMode = .never
        
        return hostingController
    }
}
