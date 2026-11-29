//
//  PerfumeryHistoryModule.swift
//  PerfumeSoul
//
//  Created by afon.com on 16.03.2026.
//  Copyright © 2026 afon.com. All rights reserved.
//

import SwiftUI

final class PerfumeryHistoryModule {
    static func build(
        navigationController: UINavigationController?,
        historyFact: PerfumeryHistory,
        requestManager: RequestManager
    ) -> UIViewController {
        let viewModel = PerfumeryHistoryViewModel(historyFact: historyFact)
        let router = PerfumeryHistoryRouterImpl(navigationController: navigationController)
        let presenter = PerfumeryHistoryPresenterImpl(
            viewModel: viewModel,
            router: router,
            perfumeryHistoryService: PerfumeryHistoryServiceImpl(requestManager: requestManager)
        )
        
        let view = PerfumeryHistoryScreen(viewModel: viewModel, presenter: presenter)
        
        let hostingController = UIHostingController(rootView: view)
        hostingController.title = nil
        hostingController.navigationItem.largeTitleDisplayMode = .never
        
        return hostingController
    }
}
