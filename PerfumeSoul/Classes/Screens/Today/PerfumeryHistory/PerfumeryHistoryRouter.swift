//
//  PerfumeryHistoryRouter.swift
//  PerfumeSoul
//
//  Created by afon.com on 16.03.2026.
//  Copyright © 2026 afon.com. All rights reserved.
//

import UIKit

protocol PerfumeryHistoryRouter {
    
}

final class PerfumeryHistoryRouterImpl {
    private weak var navigationController: UINavigationController?

    init(navigationController: UINavigationController?) {
        self.navigationController = navigationController
    }
}

extension PerfumeryHistoryRouterImpl: PerfumeryHistoryRouter {
    
}
