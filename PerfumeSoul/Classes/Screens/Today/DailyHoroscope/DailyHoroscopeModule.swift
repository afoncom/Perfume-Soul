//
//  DailyHoroscopeModule.swift
//  PerfumeSoul
//
//  Created by afon.com on 16.03.2026.
//  Copyright © 2026 afon.com. All rights reserved.
//

import SwiftUI

final class DailyHoroscopeModule {
    static func build(
        navigationController: UINavigationController?,
        personalDailyHoroscope: DailyHoroscope,
        dailyHoroscopes: [DailyHoroscope],
        dailyHoroscopeService: DailyHoroscopeService
    ) -> UIViewController {
        let viewModel = DailyHoroscopeViewModel(
            personalDailyHoroscope: personalDailyHoroscope,
            dailyHoroscopes: dailyHoroscopes
        )
        let router = DailyHoroscopeRouterImpl(navigationController: navigationController)
        let presenter = DailyHoroscopePresenterImpl(
            viewModel: viewModel,
            router: router,
            dailyHoroscopeService: dailyHoroscopeService
        )
        
        let view = DailyHoroscopeScreen(viewModel: viewModel, presenter: presenter)
        
        let hostingController = UIHostingController(rootView: view)
        hostingController.title = L10n.Screen.todayEnergy
        hostingController.navigationItem.largeTitleDisplayMode = .never
        
        return hostingController
    }
}
