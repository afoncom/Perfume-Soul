//
//  NavigationControllerContainer.swift
//  PerfumeSoul
//
//  Created by afon.com on 24.06.2026.
//

import SwiftUI

struct NavigationControllerContainer: UIViewControllerRepresentable {
    let navigationController: UINavigationController
    
    init(navigationController: UINavigationController) {
        self.navigationController = navigationController
    }
    
    func makeUIViewController(context: Context) -> UINavigationController {
        navigationController
    }
    
    func updateUIViewController(_ navigationController: UINavigationController, context: Context) {
        
    }
}
