//
//  SimilarPerfumeSelectionRouter.swift
//  PerfumeSoul
//
//  Created by afon.com on 16.03.2026.
//  Copyright © 2026 afon.com. All rights reserved.
//

import UIKit

protocol SimilarPerfumeSelectionRouter {
    func showSimilarPerfumesScreen(selectedPerfumes: [Perfume])
}

final class SimilarPerfumeSelectionRouterImpl {
    private weak var navigationController: UINavigationController?
    private let imageLoader: PerfumeImageLoader
    private let requestManager: RequestManager

    init(
        navigationController: UINavigationController?,
        requestManager: RequestManager,
        imageLoader: PerfumeImageLoader
    ) {
        self.navigationController = navigationController
        self.requestManager = requestManager
        self.imageLoader = imageLoader
    }
}

extension SimilarPerfumeSelectionRouterImpl: SimilarPerfumeSelectionRouter {
    func showSimilarPerfumesScreen(selectedPerfumes: [Perfume]) {
        navigationController?.pushViewController(
            SimilarPerfumesModule.build(
                navigationController: navigationController,
                selectedPerfumes: selectedPerfumes,
                requestManager: requestManager,
                imageLoader: imageLoader
            ),
            animated: true
        )
    }
}
